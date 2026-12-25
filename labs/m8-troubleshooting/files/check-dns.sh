#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-dns: slow_lookups = how many of 10 lookups in a row took 1 s or more. NA when they are
# all fast for the wrong reason: a hosts entry, another nameserver, no dns source.
n=0
i=0
while [ "$i" -lt 10 ]; do
	i=$((i + 1))
	a=$(timeout 1 getent ahostsv4 api.lab.internal | awk 'NR == 1 { print $1 }')
	[ "$a" = 10.0.2.10 ] || n=$((n + 1))
done

v=$n
bad() {
	echo "$1" >&2
	[ "$n" -gt 0 ] || v=NA
}
ns=$(awk '$1 == "nameserver" { print $2 }' /etc/resolv.conf | sort -u)
[ "$ns" = 10.0.53.53 ] || bad "nameservers in resolv.conf: $(echo "$ns" | tr '\n' ' ')"
if awk '{ sub(/#.*/, ""); for (i = 2; i <= NF; i++) { h = tolower($i); sub(/\.$/, "", h); if (h == "api.lab.internal") f = 1 } } END { exit !f }' /etc/hosts; then
	bad "/etc/hosts has an entry for api.lab.internal"
fi
sed -n 's/#.*//; s/^hosts:[[:space:]]*//p' /etc/nsswitch.conf | grep -qw dns || bad "the hosts: line has no dns source"
case "$(ip -o route get 10.0.53.53 2>/dev/null)" in
*"via 10.0.1.254 dev eth1 "*) ;;
*) bad "10.0.53.53 is not reached through r1" ;;
esac
ans=$(dig +short +time=1 +tries=1 api.lab.internal 2>&1)
[ "$ans" = 10.0.2.10 ] || bad "dig: $ans"
printf 'slow_lookups=%s' "$v"
