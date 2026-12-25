#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-cause: cause_ok=1 when the old timeout is recorded and the live one is <= 60 s.
f=/root/results/m6-ct.txt
ok=0
was=$(awk -F= '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == "udp_timeout_was" { gsub(/[ \t\r]/, "", $2); v = $2 } END { print v }' "$f" 2>/dev/null)
live=$(sysctl -n net.netfilter.nf_conntrack_udp_timeout)
if [ "$was" = 3600 ] && [ "$live" -le 60 ]; then
	ok=1
else
	echo "udp_timeout_was=${was:-none} live=$live" >&2
fi
printf 'cause_ok=%s' "$ok"
