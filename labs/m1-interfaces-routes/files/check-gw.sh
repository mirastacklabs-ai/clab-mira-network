#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-gw: gw_ok=1 when h1 reaches 10.0.2.1 through 10.0.1.254 and that next hop
# answers a ping with a resolved neighbour entry.
ok=0
route=$(ip -o route get 10.0.2.1 2>/dev/null)
case "$route" in
*"via 10.0.1.254 dev eth1 "*)
	if ping -c1 -W1 10.0.1.254 >/dev/null 2>&1; then
		ip -j neigh show 10.0.1.254 dev eth1 |
			jq -e '.[0] | .lladdr != null and (.state | any(. == "REACHABLE" or . == "STALE" or . == "DELAY"))' >/dev/null &&
			ok=1
	else
		echo "10.0.1.254 does not answer" >&2
	fi
	;;
*) echo "route: $route" >&2 ;;
esac
printf 'gw_ok=%s' "$ok"
