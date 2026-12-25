#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-loop: fabric_ok=1 when the results file says spine_as=65000 and paths=2, h1 reaches
# leaf2's loopback, and flows with different ports cross both spines.
f=/root/results/m7-fabric.txt

value() {
	awk -F= -v want="$1" '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == want { v = $2; gsub(/[ \t\r]/, "", v); last = v } END { print last }' "$f" 2>/dev/null
}

ok=0
as=$(value spine_as)
paths=$(value paths)
if [ "$as" != 65000 ] || [ "$paths" != 2 ]; then
	echo "saved spine_as=${as:-none} paths=${paths:-none}" >&2
elif ! ping -c2 -i0.2 -W1 10.254.0.12 >&2; then
	echo "no reply from 10.254.0.12" >&2
else
	one=0
	two=0
	port=33434
	while [ "$port" -lt 33458 ]; do
		hop=$(traceroute -n -f 2 -m 2 -q 1 -w 0.3 -p "$port" 10.254.0.12 2>/dev/null | awk '$1 == 2 { print $2 }')
		case "$hop" in
		10.255.1.1) one=1 ;;
		10.255.2.1) two=1 ;;
		esac
		[ "$one$two" = 11 ] && break
		port=$((port + 1))
	done
	if [ "$one$two" = 11 ]; then
		ok=1
	else
		echo "spine1 seen=$one spine2 seen=$two" >&2
	fi
fi
printf 'fabric_ok=%s' "$ok"
