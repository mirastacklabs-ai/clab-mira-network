#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-path: path_ok=1 when no netem on r2 drops packets, r2 forwards, and it has
# forwarded packets.
ok=0
q=$(tc -j qdisc show)
fwd=$(cat /proc/sys/net/ipv4/ip_forward)
dg=$(nstat -asz IpForwDatagrams 2>/dev/null | awk '$1 == "IpForwDatagrams" { print $2 }')
if echo "$q" | jq -e '[.[] | select(.kind == "netem") | .options | to_entries[]
	| select(.key | startswith("loss")) | .value
	| if type == "object" then (.loss // 1) else 1 end | select(. > 0)] | length == 0' >/dev/null &&
	[ "$fwd" = 1 ] && [ "${dg:-0}" -gt 0 ]; then
	ok=1
else
	echo "ip_forward=$fwd IpForwDatagrams=${dg:-none}" >&2
	echo "$q" >&2
fi
printf 'path_ok=%s' "$ok"
