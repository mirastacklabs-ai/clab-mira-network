#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-ttl: ttl_ok=1 when ttl in the results file equals the TTL of a reply that
# comes from h2 now, through one router.
f=/root/results/m1-path.txt
ok=0
saved=$(awk -F= '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == "ttl" { gsub(/[ \t\r]/, "", $2); v = $2 } END { print v }' "$f" 2>/dev/null)
live=$(ping -c1 -W1 10.0.2.1 2>/dev/null | sed -n 's/.* from 10\.0\.2\.1: .* ttl=\([0-9]*\) .*/\1/p')
if [ "$live" = 63 ] && [ "$saved" = "$live" ]; then
	ok=1
else
	echo "saved=${saved:-none} live=${live:-none}" >&2
fi
printf 'ttl_ok=%s' "$ok"
