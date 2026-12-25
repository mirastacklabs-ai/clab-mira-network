#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-drops: growth of TcpExtListenDrops over 5 s while the server keeps up with
# the load (at least 256 accepts and passive opens in the same 5 s).
MIN=256

counter() {
	nstat -asz "$1" 2>/dev/null | awk -v n="$1" '$1 == n { print $2 }'
}
accepted() {
	sed -n 's/^accepted=\([0-9]*\)$/\1/p' /run/m3/accepted 2>/dev/null
}

a1=$(accepted)
o1=$(counter TcpPassiveOpens)
d1=$(counter TcpExtListenDrops)
sleep 5
a2=$(accepted)
o2=$(counter TcpPassiveOpens)
d2=$(counter TcpExtListenDrops)

acc=$((${a2:-0} - ${a1:-0}))
opens=$((${o2:-0} - ${o1:-0}))
drops=$((${d2:-0} - ${d1:-0}))
echo "accepted=$acc passive_opens=$opens listen_drops=$drops in 5s" >&2
if pgrep -x m3-srv >/dev/null && [ "$acc" -ge "$MIN" ] && [ "$opens" -ge "$MIN" ]; then
	printf 'drops_5s=%s' "$drops"
else
	printf 'drops_5s=NA'
fi
