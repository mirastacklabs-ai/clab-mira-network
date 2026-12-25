#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-retrans: retrans_ok=1 when retrans= in the results file is between 1 and
# h1's cumulative count of retransmitted segments (it only grows).
f=/root/results/m4-hop.txt
ok=0
saved=$(awk -F= '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == "retrans" { gsub(/[ \t\r]/, "", $2); v = $2 } END { print v }' "$f" 2>/dev/null)
live=$(nstat -asz TcpRetransSegs 2>/dev/null | awk '$1 == "TcpRetransSegs" { print $2 }')
case "$saved" in
'' | *[!0-9]*) echo "retrans=${saved:-none} is not a whole number" >&2 ;;
*)
	if [ "${#saved}" -le 12 ] && [ "$saved" -ge 1 ] && [ "$saved" -le "${live:-0}" ]; then
		ok=1
	else
		echo "retrans=$saved TcpRetransSegs=${live:-none}" >&2
	fi
	;;
esac
printf 'retrans_ok=%s' "$ok"
