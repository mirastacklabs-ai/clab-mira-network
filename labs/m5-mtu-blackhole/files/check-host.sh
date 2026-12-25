#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-hosts / t2-h1: <key>=1 when this host still has its original MTU, path MTU
# settings and lab route, so the network fix, not a host workaround, is in place.
# usage: check-host.sh h1|h2
case "$1" in
h1) key=h1_ok peer=10.0.2.1 gw=10.0.1.254 advmss=1460 ;;
h2) key=hosts_ok peer=10.0.1.1 gw=10.0.2.254 advmss= ;;
*) exit 2 ;;
esac
ok=1
bad() {
	echo "$1" >&2
	ok=0
}
mtu=$(ip -j link show eth1 | jq -r '.[0].mtu')
[ "$mtu" = 1500 ] || bad "eth1 mtu is $mtu"
[ "$(sysctl -n net.ipv4.tcp_mtu_probing)" = 0 ] || bad "tcp_mtu_probing is on"
[ "$(sysctl -n net.ipv4.ip_no_pmtu_disc)" = 0 ] || bad "path MTU discovery is off"
# policy rules can steer some traffic around the path that route lookups show
rules4=$(ip -4 rule show | tr -s ' \t' ' ' | sed 's/ $//')
[ "$rules4" = "0: from all lookup local
32766: from all lookup main
32767: from all lookup default" ] || bad "policy rules: $rules4"
# configured routes only: a learned path MTU is a cache entry and is fine
routes=$(ip -4 route show table all) || bad "cannot read routes"
echo "$routes" | grep -v '^ *cache' | grep -qwE 'mtu|window' && bad "a route sets an mtu or window"
if [ -n "$advmss" ]; then
	echo "$routes" | grep -w advmss | grep -vqE "advmss $advmss( |\$)" && bad "a route changes advmss"
else
	echo "$routes" | grep -qw advmss && bad "a route sets advmss"
fi
route=$(ip -o route get "$peer" 2>/dev/null)
case "$route" in
*"via $gw dev eth1 "*) ;;
*) bad "route to $peer: $route" ;;
esac
if [ -n "$advmss" ]; then
	case "$route " in
	*"advmss $advmss "*) ;;
	*) bad "the route to $peer lost advmss $advmss" ;;
	esac
fi
if [ "$1" = h2 ]; then
	pids=$(ss -Htlnp 'sport = :8080' | grep -o 'pid=[0-9]*' | cut -d= -f2)
	[ -n "$pids" ] || bad "nothing listens on port 8080"
	for pid in $pids; do
		cmd=$(tr '\0' ' ' <"/proc/$pid/cmdline" 2>/dev/null)
		case "$cmd" in
		"busybox httpd "*) ;;
		*) bad "port 8080 is served by: $cmd" ;;
		esac
	done
fi
rules=$(nft list ruleset 2>/dev/null) || bad "cannot read the ruleset"
echo "$rules" | grep -qE 'maxseg|frag-off' && bad "a local nft rule rewrites packets"
printf '%s=%s' "$key" "$ok"
