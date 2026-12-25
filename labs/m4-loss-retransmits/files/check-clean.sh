#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-clean: send 4 MiB or more to h2 on the port kept for checks and print the
# retransmitted segments as a percentage of the segments that arrived (NA if
# the transfer did not run). Capped at 100 Mbit/s.
pct=NA
for _ in 1 2 3; do
	out=$(timeout -k 1 8 iperf3 -c 10.0.2.1 -p 5202 -n 4M -b 100M -J --connect-timeout 3000 2>/dev/null)
	# under loss the test ends with data still queued, so count what arrived
	v=$(echo "$out" | jq -r 'if .error then empty
		elif .end.sum_sent.bytes >= 4194304 and .end.sum_received.bytes >= 1048576
		then .end.sum_sent.retransmits * 100 / (.end.sum_received.bytes / 1448)
		else empty end' 2>/dev/null)
	if [ -n "$v" ]; then
		pct=$(awk -v v="$v" 'BEGIN { printf "%.2f", v }')
		echo "$out" | jq -c '{sent: .end.sum_sent.bytes, received: .end.sum_received.bytes, retransmits: .end.sum_sent.retransmits}' >&2
		break
	fi
	echo "$out" | jq -c '{error, sent: .end.sum_sent.bytes, received: .end.sum_received.bytes}' >&2
	# only a busy server is worth another try; 3 x 8 s would pass the check's limit
	case "$out" in *"server is busy"*) sleep 1 ;; *) break ;; esac
done
printf 'retrans_pct=%s' "$pct"
