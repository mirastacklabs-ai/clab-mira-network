#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-loop: fabric_ok=1 when h1 reaches leaf2's loopback, flows with different ports are
# answered by both spines, and the results file holds spine_as=65000 and spines_seen=
# the hop-2 addresses of those flows.
f=/root/results/m7-fabric.txt

value() {
	awk -F= -v want="$1" '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == want { v = $2; gsub(/[ \t\r]/, "", v); last = v } END { print last }' "$f" 2>/dev/null
}

ok=0
as=$(value spine_as)
seen=$(value spines_seen | tr ',' '\n' | sed '/^$/d' | sort -u | tr '\n' ' ')
if [ "$as" != 65000 ] || [ -z "$seen" ]; then
	echo "saved spine_as=${as:-none} spines_seen=${seen:-none}" >&2
elif ! ping -c2 -i0.2 -W1 10.254.0.12 >&2; then
	echo "no reply from 10.254.0.12" >&2
else
	hops=
	port=33434
	while [ "$port" -lt 33458 ]; do
		hop=$(traceroute -n -f 2 -m 2 -q 1 -w 0.3 -p "$port" 10.254.0.12 2>/dev/null | awk '$1 == 2 { print $2 }')
		case "$hop" in
		10.255.1.1 | 10.255.2.1) hops="$hops$hop
" ;;
		esac
		live=$(printf '%s' "$hops" | sort -u | tr '\n' ' ')
		[ "$live" = "10.255.1.1 10.255.2.1 " ] && break
		port=$((port + 1))
	done
	if [ "$live" = "10.255.1.1 10.255.2.1 " ] && [ "$seen" = "$live" ]; then
		ok=1
	else
		echo "saved=[$seen] seen now=[$live]" >&2
	fi
fi
printf 'fabric_ok=%s' "$ok"
