#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-slow: slow plus failed connections in the bursts that finish in the next
# 5 s; needs at least 4 full bursts and a live load generator.
log=/run/m3/load.log

bursts() {
	sed -n 's/^bursts=\([0-9]*\)$/\1/p' /run/m3/bursts 2>/dev/null
}

from=$(wc -l <"$log" 2>/dev/null)
b1=$(bursts)
sleep 5
b2=$(bursts)
new=$(tail -n "+$((${from:-0} + 1))" "$log" 2>/dev/null)
echo "$new" >&2
if pgrep -x m3-load >/dev/null && [ "${b2:-0}" -gt "${b1:-0}" ]; then
	echo "$new" | awk '
		/^ts=[0-9]+ sent=64 ok=[0-9]+ slow=[0-9]+ fail=[0-9]+$/ {
			n++
			split($4, s, "="); split($5, f, "="); sum += s[2] + f[2]
		}
		END { if (n >= 4) printf "slow_5s=%d", sum; else printf "slow_5s=NA" }'
else
	echo "m3-load is not running or not finishing bursts" >&2
	printf 'slow_5s=NA'
fi
