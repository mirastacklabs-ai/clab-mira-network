#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-where: where_ok=1 when the results file names the router that drops the
# ICMP errors and h2 answers now.
f=/root/results/m5-mtu.txt
ok=0
saved=$(awk -F= '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == "icmp_dropped_by" { v = tolower($2); gsub(/[ \t\r]/, "", v) } END { print v }' "$f" 2>/dev/null)
if [ "$saved" != r2 ]; then
	echo "icmp_dropped_by in $f is ${saved:-missing}" >&2
elif ping -c1 -W1 10.0.2.1 >/dev/null 2>&1; then
	ok=1
else
	echo "10.0.2.1 does not answer" >&2
fi
printf 'where_ok=%s' "$ok"
