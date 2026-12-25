#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-slow: a burst of 64 connects of its own; counts those not answered within
# 900 ms. The load generator must be running and finishing bursts.
bursts() {
	sed -n 's/^bursts=\([0-9]*\)$/\1/p' /run/m3/bursts 2>/dev/null
}

# fire right after a load burst has finished, in the idle gap before the next one
b1=$(bursts)
b2=$b1
for _ in $(seq 1 30); do
	sleep 0.1
	b2=$(bursts)
	[ "$b2" != "$b1" ] && break
done
n=NA
if pgrep -x m3-load >/dev/null && [ -n "$b1" ] && [ -n "$b2" ] && [ "$b2" -gt "$b1" ]; then
	n=$(/usr/local/bin/m3-probe) || n=NA
else
	echo "m3-load is not running or not finishing bursts" >&2
fi
printf 'slow_5s=%s' "$n"
