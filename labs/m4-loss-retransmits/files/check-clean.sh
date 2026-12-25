#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-clean: send 4 MiB or more between h1 and h2 on the port kept for checks,
# in both directions, and print the retransmitted segments as a percentage of
# the segments that arrived: the lower of two runs for each direction, then the
# worse direction (NA if a transfer did not run on the lab path). Capped at
# 100 Mbit/s. With the argument "probe", print one line for each direction.
mode=${1:-check}
own=/run/m4/check-retrans
start=$(date +%s)

retrans_total() {
	nstat -asz TcpRetransSegs 2>/dev/null | awk '$1 == "TcpRetransSegs" { print $2 }'
}

# what this check makes h1 resend is not the learner's own traffic: record one
# difference over the whole script, so what trails between runs counts too
first=$(retrans_total)
record() {
	last=$(retrans_total)
	mkdir -p /run/m4 && echo $((${last:-0} - ${first:-0})) >>"$own"
}
trap record EXIT
trap 'exit 1' INT TERM

# one transfer; prints the percentage, or nothing
run() {
	flag=
	[ "$1" = rev ] && flag=-R
	# shellcheck disable=SC2086
	out=$(timeout -k 1 5 iperf3 -c 10.0.2.1 -p 5202 -n 4M -b 100M -J --connect-timeout 2000 $flag 2>/dev/null)
	echo "$1 $(echo "$out" | jq -c '{error, mss: .start.tcp_mss_default, from: .start.connected[0].local_host,
		sent: .end.sum_sent.bytes, received: .end.sum_received.bytes,
		retransmits: .end.sum_sent.retransmits, min_rtt: .end.streams[0].sender.min_rtt}' 2>/dev/null)" >&2
	# under loss the test ends with data still queued, so count what arrived;
	# forward data crosses the WAN delay, so its round trip is 2 ms or more
	echo "$out" | jq -r --arg dir "$1" 'if .error then empty
		elif .start.tcp_mss_default != 1448 or .start.connected[0].local_host != "10.0.1.1" then empty
		elif .end.sum_sent.bytes < 4194304 or .end.sum_received.bytes < 1048576 then empty
		elif $dir == "fwd" and (.end.streams[0].sender.min_rtt // 0) < 2000 then empty
		else .end.sum_sent.retransmits * 100 / (.end.sum_received.bytes / .start.tcp_mss_default)
		end' 2>/dev/null
}

# the lower of two runs, with one more try if a run gives nothing
measure() {
	best=
	good=0
	tries=0
	while [ "$good" -lt 2 ] && [ "$tries" -lt 3 ] && [ $(($(date +%s) - start)) -lt 20 ]; do
		tries=$((tries + 1))
		v=$(run "$1")
		if [ -n "$v" ]; then
			good=$((good + 1))
			best=$(awk -v a="${best:-$v}" -v b="$v" 'BEGIN { printf "%.2f", (a + 0 < b + 0) ? a : b }')
		else
			sleep 1
		fi
	done
	echo "${best:-NA}"
}

fwd=NA
rev=NA
# a policy rule can steer by protocol or mark, which "ip route get" does not show
rules4=$(ip -4 rule show | tr -s ' \t' ' ')
default_rules='0: from all lookup local
32766: from all lookup main
32767: from all lookup default'
route=$(ip -o route get 10.0.2.1 2>/dev/null)
if [ "$rules4" != "$default_rules" ]; then
	echo "policy rules added: $rules4" >&2
else
	case "$route" in
	"10.0.2.1 via 10.0.1.254 dev eth1 "*)
		fwd=$(measure fwd)
		rev=$(measure rev)
		;;
	*) echo "10.0.2.1 is not routed via 10.0.1.254 dev eth1: $route" >&2 ;;
	esac
fi

if [ "$mode" = probe ]; then
	printf 'fwd_retrans_pct=%s\nrev_retrans_pct=%s\n' "$fwd" "$rev"
elif [ "$fwd" = NA ] || [ "$rev" = NA ]; then
	printf 'retrans_pct=NA'
else
	printf 'retrans_pct=%s' "$(awk -v a="$fwd" -v b="$rev" 'BEGIN { printf "%.2f", (a + 0 > b + 0) ? a : b }')"
fi
