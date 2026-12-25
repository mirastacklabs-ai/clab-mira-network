#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Verifies a router's end of the provider link.
case "$1" in
r1) links="eth1 eth2 eth3" wan=eth2 lan=eth1 src=10.0.1.1 dst=10.0.2.10 gw=10.255.0.1 ;;
r2) links="eth1 eth2" wan=eth1 lan=eth2 src=10.0.2.10 dst=10.0.1.1 gw=10.255.0.0 ;;
*) exit 2 ;;
esac
v=$(ip -j link show "$wan" | jq -r '.[0].mtu // "NA"')
route=$(ip -o route get "$dst" from "$src" iif "$lan" 2>&1)
case "$route" in
*"via $gw dev $wan "*) ;;
*)
	echo "route to $dst: $route" >&2
	v=NA
	;;
esac
# a learned path MTU is a cache entry, a configured one is not
if ip -4 route show table all | grep -v '^ *cache' | grep -qw mtu; then
	echo "a route sets an mtu" >&2
	v=NA
fi
# only the three default rules: a policy rule can send some packets another way
rules=$(ip -4 rule show)
if [ "$(echo "$rules" | awk '{ print $1 }' | tr '\n' ' ')" != "0: 32766: 32767: " ]; then
	echo "policy rules: $rules" >&2
	v=NA
fi
# nothing may send packets around the forwarding path
if nft list ruleset 2>/dev/null | grep -qE '(^|[[:space:]])(fwd|dup) (ip6? )?to '; then
	echo "an nft rule forwards or copies packets elsewhere" >&2
	v=NA
fi
for i in $links; do
	if [ -n "$(tc filter show dev "$i" 2>/dev/null; tc filter show dev "$i" ingress 2>/dev/null; tc filter show dev "$i" egress 2>/dev/null)" ]; then
		echo "a tc filter on $i" >&2
		v=NA
	fi
done
printf 'wan_mtu=%s' "$v"
