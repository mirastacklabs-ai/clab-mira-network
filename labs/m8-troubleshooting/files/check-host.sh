#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Compares a host's network settings with their start values.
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
rules=$(nft -s list ruleset 2>/dev/null) || bad "cannot read the ruleset"
[ "$rules" = "$(cat /run/mira/nft.start)" ] || bad "the nftables rules differ from the start"
[ "$(cat /proc/net/ip_tables_names 2>/dev/null)" = "$(cat /run/mira/iptables.start)" ] || bad "iptables tables were added"
if [ "$1" = c1 ]; then
	tcp=$(sysctl net.ipv4.tcp_rmem net.ipv4.tcp_window_scaling net.ipv4.tcp_moderate_rcvbuf)
	[ "$tcp" = "$(cat /run/mira/tcp.start)" ] || bad "TCP receive settings changed: $tcp"
fi
# only the three default rules: a policy rule can send some packets another way
policy=$(ip -4 rule show)
[ "$(echo "$policy" | awk '{ print $1 }' | tr '\n' ' ')" = "0: 32766: 32767: " ] || bad "policy rules: $policy"
printf '%s=%s' "$key" "$ok"
