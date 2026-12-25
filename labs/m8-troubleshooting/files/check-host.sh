#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-hosts / t3-c1: <key>=1 when this host still has its original MTU, path MTU settings and
# lab route, so the network fix, not a host workaround, is in place.
# usage: check-host.sh c1|web1
case "$1" in
c1) key=c1_ok peer=10.0.2.10 gw=10.0.1.254 advmss=1460 ;;
web1) key=hosts_ok peer=10.0.1.1 gw=10.0.2.254 advmss= ;;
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
rules=$(nft list ruleset 2>/dev/null) || bad "cannot read the ruleset"
# Docker's own rules (for 127.0.0.11) are always there
echo "$rules" | grep -qE 'maxseg|frag-off|10\.0\.' && bad "a local nft rule rewrites or redirects lab packets"
# only the three default rules: a policy rule can send some packets another way
policy=$(ip -4 rule show)
[ "$(echo "$policy" | awk '{ print $1 }' | tr '\n' ' ')" = "0: 32766: 32767: " ] || bad "policy rules: $policy"
printf '%s=%s' "$key" "$ok"
