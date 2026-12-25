#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-hop: hop_ok=1 when the results file names the router and interface that
# drop packets, and h1 has resent at least 20 segments outside the checks' own
# transfers.
f=/root/results/m4-hop.txt
ok=0
val() {
	awk -F= -v want="$1" '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == want { gsub(/[ \t\r]/, "", $2); v = tolower($2) } END { print v }' "$f" 2>/dev/null
}
hop=$(val hop)
dev=$(val dev)
live=$(nstat -asz TcpRetransSegs 2>/dev/null | awk '$1 == "TcpRetransSegs" { print $2 }')
own=$(awk '{ s += $1 } END { print s + 0 }' /run/m4/check-retrans 2>/dev/null)
mine=$((${live:-0} - ${own:-0}))
if [ "$hop" = r2 ] && [ "$dev" = eth2 ] && [ "$mine" -ge 20 ]; then
	ok=1
else
	echo "hop=${hop:-none} dev=${dev:-none} TcpRetransSegs=${live:-none} by_checks=${own:-0}" >&2
fi
printf 'hop_ok=%s' "$ok"
