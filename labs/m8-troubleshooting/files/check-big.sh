#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Downloads the large file on c1 and verifies it.
url=http://10.0.2.10:8080
ok=0
tmp=$(mktemp)
route=$(ip -o route get 10.0.2.10 2>/dev/null)
# two routers on the path: c1 -> r1 -> r2 -> web1
ping -c3 -W1 10.0.2.10 2>/dev/null | grep -q ' ttl=62 ' || route="not two hops away"
rx0=$(cat /sys/class/net/eth1/statistics/rx_bytes)
if curl -q -fsS --noproxy '*' --max-time 10 -o "$tmp" "$url/blob.bin" 2>"$tmp.err"; then
	rx1=$(cat /sys/class/net/eth1/statistics/rx_bytes)
	want=$(curl -q -fsS --noproxy '*' --max-time 3 "$url/blob.sha256" | awk '{ print $1 }')
	got=$(sha256sum "$tmp" | awk '{ print $1 }')
	size=$(wc -c <"$tmp")
	if [ "$size" -ne 262144 ] || [ -z "$want" ] || [ "$got" != "$want" ]; then
		echo "bad file: size=$size sha=$got want=${want:-none}" >&2
	elif [ $((rx1 - rx0)) -lt 262144 ]; then
		echo "the file did not arrive on eth1" >&2
	else
		case "$route" in
		*"via 10.0.1.254 dev eth1 "*) ok=1 ;;
		*) echo "route: $route" >&2 ;;
		esac
	fi
else
	echo "download failed: $(cat "$tmp.err") ($(wc -c <"$tmp") bytes)" >&2
fi
rm -f "$tmp" "$tmp.err"
printf 'big_ok=%s' "$ok"
