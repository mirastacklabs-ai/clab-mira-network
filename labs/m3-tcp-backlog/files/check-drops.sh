#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-drops: growth of TcpExtListenDrops over 5 s while the server keeps up with
# the load (at least 160 accepts and passive opens in the same 5 s) and the load
# really comes in bursts (the accept queue is seen to hold at least 10).
# shellcheck source=/dev/null
. /opt/lab/listener.sh
MIN=160
PEAK=10

counter() {
	nstat -asz "$1" 2>/dev/null | awk -v n="$1" '$1 == n { print $2 }'
}
accepted() {
	sed -n 's/^accepted=\([0-9]*\)$/\1/p' /run/m3/accepted 2>/dev/null
}

a1=$(accepted)
o1=$(counter TcpPassiveOpens)
d1=$(counter TcpExtListenDrops)
end=$(($(date +%s%N) / 1000000 + 5000))
peak=$(while [ $(($(date +%s%N) / 1000000)) -lt "$end" ]; do
	ss -ltnH 'src 10.0.3.2:8080'
	sleep 0.02
done | awk '$2 > m { m = $2 } END { print m + 0 }')
a2=$(accepted)
o2=$(counter TcpPassiveOpens)
d2=$(counter TcpExtListenDrops)

if [ -z "$a1" ] || [ -z "$a2" ] || [ -z "$o1" ] || [ -z "$o2" ] || [ -z "$d1" ] || [ -z "$d2" ]; then
	echo "counter missing: accepted=$a1,$a2 opens=$o1,$o2 drops=$d1,$d2" >&2
	printf 'drops_5s=NA'
	exit 0
fi
acc=$((a2 - a1))
opens=$((o2 - o1))
drops=$((d2 - d1))
echo "accepted=$acc passive_opens=$opens listen_drops=$drops recvq_peak=$peak in 5s" >&2
if [ "$(srv_queue)" != NA ] && [ "$acc" -ge "$MIN" ] && [ "$opens" -ge "$MIN" ] &&
	[ "$peak" -ge "$PEAK" ]; then
	printf 'drops_5s=%s' "$drops"
else
	printf 'drops_5s=NA'
fi
