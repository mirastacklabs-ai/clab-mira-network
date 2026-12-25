#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-loss: ofo = segments that reached c1 out of order during 3 downloads of blob.bin. The check
# asks for a small MSS, so that a path MTU fault does not stop its transfers.
# NA when a transfer does not complete over eth1.
ofo() {
	awk '$1 == "TcpExt:" { if (!c) { for (i = 2; i <= NF; i++) if ($i == "TCPOFOQueue") c = i } else print $c }' /proc/net/netstat
}
tmp=$(mktemp)
v=NA
case "$(ip -o route get 10.0.2.10 2>/dev/null)" in
*"via 10.0.1.254 dev eth1 "*)
	o0=$(ofo)
	rx0=$(cat /sys/class/net/eth1/statistics/rx_bytes)
	ok=1
	for i in 1 2 3; do
		printf 'GET /blob.bin HTTP/1.0\r\n\r\n' | timeout 4 socat -t4 - TCP4:10.0.2.10:8080,mss=1300 >"$tmp" 2>/dev/null
		[ "$(wc -c <"$tmp")" -ge 262144 ] || {
			echo "transfer $i got $(wc -c <"$tmp") bytes" >&2
			ok=0
			break
		}
	done
	o1=$(ofo)
	rx1=$(cat /sys/class/net/eth1/statistics/rx_bytes)
	if [ "$ok" = 1 ] && [ $((rx1 - rx0)) -ge 786432 ]; then
		v=$((o1 - o0))
	fi
	;;
*) echo "10.0.2.10 is not reached through r1" >&2 ;;
esac
rm -f "$tmp"
printf 'ofo=%s' "$v"
