#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-wan (r2) and t2-path (r1): the router still forwards over the WAN link at
# the provider's MTU. usage: check-router.sh r1|r2
case "$1" in
r1) wan=eth2 lan=eth1 src=10.0.1.1 dst=10.0.2.1 gw=10.255.0.1 ;;
r2) wan=eth1 lan=eth2 src=10.0.2.1 dst=10.0.1.1 gw=10.255.0.0 ;;
*) exit 2 ;;
esac
ok=1
bad() {
	echo "$1" >&2
	ok=0
}
mtu=$(ip -j link show "$wan" | jq -r '.[0].mtu')
[ "$mtu" = 1400 ] || bad "$wan mtu is $mtu"
route=$(ip -o route get "$dst" from "$src" iif "$lan" 2>/dev/null)
case "$route" in
*"via $gw dev $wan "*) ;;
*) bad "route to $dst: $route" ;;
esac
# policy rules can steer some traffic around the path that route lookups show
rules4=$(ip -4 rule show | tr -s ' \t' ' ' | sed 's/ $//')
[ "$rules4" = "0: from all lookup local
32766: from all lookup main
32767: from all lookup default" ] || bad "policy rules: $rules4"
# configured routes only: a learned path MTU is a cache entry and is fine
routes=$(ip -4 route show table all) || bad "cannot read routes"
echo "$routes" | grep -v '^ *cache' | grep -qw mtu && bad "a route sets an mtu"
if [ "$1" = r1 ]; then
	[ -z "$(ss -Htln 'sport = :8080')" ] || bad "something on r1 listens on port 8080"
	printf 'path_ok=%s' "$ok"
elif [ "$ok" = 1 ]; then
	printf 'wan_mtu=%s' "$mtu"
else
	printf 'wan_mtu=NA'
fi
