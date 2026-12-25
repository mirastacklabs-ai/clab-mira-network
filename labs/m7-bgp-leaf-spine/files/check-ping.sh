#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-ping: replies from h2 across the fabric, out of 5. Counts only when h1 routes to
# 10.0.2.1 through leaf1, holds no address of that subnet, and a trace shows a spine at
# hop 2 and h2 at hop 4.
route=$(ip route get 10.0.2.1 2>/dev/null | head -n1)
local_addr=$(ip -4 -o addr show | grep -c ' inet 10\.0\.2\.')
trace=$(traceroute -n -q 1 -w 1 -m 4 10.0.2.1 2>/dev/null)
hop2=$(echo "$trace" | awk '$1 == 2 { print $2 }')
hop4=$(echo "$trace" | awk '$1 == 4 { print $2 }')
received=0
path=0
case "$route" in
*"via 10.0.1.254 dev eth1 "*)
	case "$hop2" in
	10.255.1.1 | 10.255.2.1)
		[ "$local_addr" = 0 ] && [ "$hop4" = 10.0.2.1 ] && path=1
		;;
	esac
	;;
esac
if [ "$path" = 1 ]; then
	out=$(ping -c5 -i0.2 -W1 10.0.2.1 2>&1)
	echo "$out" >&2
	received=$(echo "$out" | grep -c ' from 10\.0\.2\.1: ')
else
	echo "route=[$route] local=$local_addr hop2=${hop2:-none} hop4=${hop4:-none}" >&2
fi
printf 'received=%s' "$received"
