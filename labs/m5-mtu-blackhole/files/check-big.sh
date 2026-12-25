#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-big: big_ok=1 when h1 downloads all 2 MiB of big.bin from h2 over the lab
# link within 10 s and the checksum matches.
url=http://10.0.2.1:8080
ok=0
tmp=$(mktemp)
rx0=$(ip -j -s link show eth1 | jq '.[0].stats64.rx.bytes')
if curl -q -fsS --noproxy '*' --max-time 10 -o "$tmp" "$url/big.bin" 2>/tmp/curl.err; then
	rx1=$(ip -j -s link show eth1 | jq '.[0].stats64.rx.bytes')
	want=$(curl -q -fsS --noproxy '*' --max-time 3 "$url/big.sha256" | awk '{print $1}')
	got=$(sha256sum "$tmp" | awk '{print $1}')
	size=$(wc -c <"$tmp")
	if [ "$size" -ne 2097152 ] || [ -z "$want" ] || [ "$got" != "$want" ]; then
		echo "bad file: size=$size sha=$got want=${want:-none}" >&2
	elif [ $((rx1 - rx0)) -lt 2097152 ]; then
		echo "the file did not arrive on eth1 (rx grew by $((rx1 - rx0)) bytes)" >&2
	else
		pings=$(ping -c3 -W1 -i0.2 10.0.2.1 2>/dev/null | grep ' from 10\.0\.2\.1: ')
		if [ -n "$pings" ] && ! echo "$pings" | grep -qv ' ttl=62 '; then
			ok=1
		else
			echo "h2 is not two routers away: ${pings:-no reply}" >&2
		fi
	fi
else
	echo "download failed: $(cat /tmp/curl.err) ($(wc -c <"$tmp") bytes)" >&2
fi
rm -f "$tmp"
printf 'big_ok=%s' "$ok"
