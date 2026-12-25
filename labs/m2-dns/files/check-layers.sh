#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-layers: layers_ok=1 when the results file records the live nameserver and
# the live hosts: sources, the sources include dns, and that nameserver answers.
f=/root/results/m2-dns.txt
ok=0

saved() {
	awk -v want="$1" '{ i = index($0, "="); if (!i) next
		k = tolower(substr($0, 1, i - 1)); gsub(/[ \t\r]/, "", k)
		if (k == want) v = substr($0, i + 1) } END { print v }' "$f" 2>/dev/null | norm
}
norm() {
	tr 'A-Z,\t\r' 'a-z   ' | tr -s ' ' | sed 's/^ //; s/ $//'
}

ns=$(awk '$1 == "nameserver" { print $2; exit }' /etc/resolv.conf)
src=$(sed -n 's/#.*//; s/^[[:space:]]*hosts:[[:space:]]*//p' /etc/nsswitch.conf | tail -n 1 | norm)
s_ns=$(saved nameserver)
s_src=$(saved nsswitch_hosts)
case " $src " in *" dns "*) dns=1 ;; *) dns=0 ;; esac

if [ "$ns" = 10.0.53.53 ] && [ "$s_ns" = "$ns" ] && [ "$dns" = 1 ] && [ "$s_src" = "$src" ] &&
	[ "$(dig +short +time=1 +tries=1 api.lab.internal 2>&1)" = 10.0.80.81 ]; then
	ok=1
else
	echo "live: nameserver=${ns:-none} hosts=${src:-none}; saved: nameserver=${s_ns:-none} hosts=${s_src:-none}" >&2
fi
printf 'layers_ok=%s' "$ok"
