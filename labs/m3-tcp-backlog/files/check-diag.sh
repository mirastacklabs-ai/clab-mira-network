#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-diag: diag_ok=1 when the results file holds a drop count that the live
# counter has reached and the broken listener's queue limit, while connections
# still arrive.
f=/root/results/m3-diag.txt
ok=0

val() {
	awk -F= -v want="$1" '{ k = tolower($1); gsub(/[ \t\r]/, "", k) }
		k == want { gsub(/[ \t\r]/, "", $2); v = $2 } END { print v }' "$f" 2>/dev/null
}
counter() {
	nstat -asz "$1" 2>/dev/null | awk -v n="$1" '$1 == n { print $2 }'
}

drops=$(val listen_drops)
limit=$(val queue_limit)
o1=$(counter TcpPassiveOpens)
sleep 2
o2=$(counter TcpPassiveOpens)
live=$(counter TcpExtListenDrops)

case "$drops" in
'' | *[!0-9]*) echo "listen_drops missing or not a number" >&2 ;;
*)
	if [ -z "$o1" ] || [ -z "$o2" ] || [ -z "$live" ] || [ "$o2" -le "$o1" ]; then
		echo "no new connections in 2 s: is the client load running?" >&2
	elif [ "$drops" -gt 0 ] && [ "$drops" -le "$live" ] && [ "$limit" = 1 ]; then
		ok=1
	else
		echo "listen_drops=$drops live=$live queue_limit=${limit:-none}" >&2
	fi
	;;
esac
printf 'diag_ok=%s' "$ok"
