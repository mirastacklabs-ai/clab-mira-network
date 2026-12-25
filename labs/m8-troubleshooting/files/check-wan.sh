#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-wan / t3-wan-r1: wan_mtu=<MTU of this router's WAN end>, only while the traffic from the
# other side of the router is still forwarded over that link and no route sets an MTU. NA if not.
# usage: check-wan.sh r1|r2
case "$1" in
r1) wan=eth2 lan=eth1 src=10.0.1.1 dst=10.0.2.10 gw=10.255.0.1 ;;
r2) wan=eth1 lan=eth2 src=10.0.2.10 dst=10.0.1.1 gw=10.255.0.0 ;;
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
printf 'wan_mtu=%s' "$v"
