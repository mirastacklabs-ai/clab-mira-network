#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-edge: edge_ok=1 while r2 still keeps its other ICMP errors to itself: a packet to a closed
# UDP port of r2 gets no answer (no "port unreachable"), though r2 itself answers a ping.
ok=0
if ! ping -c1 -W1 10.0.2.254 >/dev/null 2>&1; then
	echo "r2 does not answer" >&2
else
	out=$(dig +time=1 +tries=1 -p 9 @10.0.2.254 probe 2>&1)
	case "$out" in
	*"timed out"*) ok=1 ;;
	*) echo "r2 sends port unreachable: $(echo "$out" | grep -i refused | head -n1)" >&2 ;;
	esac
fi
printf 'edge_ok=%s' "$ok"
