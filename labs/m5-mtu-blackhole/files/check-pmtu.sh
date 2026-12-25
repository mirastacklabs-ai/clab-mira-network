#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-pmtu: pmtu_ok=1 when the results file says path_mtu=1400 and a 1400-byte
# unfragmentable packet reaches h2 and comes back now.
f=/root/results/m5-mtu.txt
ok=0
saved=$(awk -F= '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == "path_mtu" { v = $2; gsub(/[ \t\r]/, "", v) } END { print v }' "$f" 2>/dev/null)
if [ "$saved" != 1400 ]; then
	echo "path_mtu in $f is ${saved:-missing}" >&2
elif ping -M 'do' -c1 -W1 -s 1372 10.0.2.1 >/dev/null 2>&1; then
	ok=1
else
	echo "a 1400 byte packet does not get through" >&2
fi
printf 'pmtu_ok=%s' "$ok"
