#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# SLO monitor on c1: one sample a second; "once" takes a single sample.
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH
K=8
want=10.0.2.10
size=262144
dir=/run/m8

ofo() {
	awk '$1 == "TcpExt:" { if (!c) { for (i = 2; i <= NF; i++) if ($i == "TCPOFOQueue") c = i } else print $c }' /proc/net/netstat
}
rx() {
	cat /sys/class/net/eth1/statistics/rx_bytes
}
# keep the last 300 lines of $1
trim() {
	tail -n 300 "$1" >"$1.tmp" && mv "$1.tmp" "$1"
}

# one sample: sets r to what failed (empty when good) and d to the out-of-order count
sample() {
	r=
	a=$(timeout 1 getent ahostsv4 api.lab.internal | awk 'NR == 1 { print $1 }')
	[ "$a" = "$want" ] || r="$r dns"
	o0=$(ofo)
	rx0=$(rx)
	got=$(curl -q -fsS --noproxy '*' --max-time 3 -o /dev/null -w '%{size_download}' http://api.lab.internal:8080/blob.bin 2>/dev/null) || got=
	d=$(($(ofo) - o0))
	if [ "$got" != "$size" ]; then
		r="$r http"
	elif [ $(($(rx) - rx0)) -lt "$size" ]; then
		r="$r path"
	fi
	case "$(ip -o route get "$want" 2>/dev/null)" in
	*"via 10.0.1.254 dev eth1 "*) ;;
	*) r="$r path" ;;
	esac
	[ "$d" -le "$K" ] || r="$r ofo"
}

if [ "${1:-}" = once ]; then
	sample
	[ -z "$r" ] && exit 0
	echo "live sample failed:$r (out of order: $d)" >&2
	exit 1
fi

mkdir -p "$dir"
# one monitor only
exec 9>"$dir/slo.lock"
flock -n 9 || {
	echo "m8-slo: already running" >&2
	exit 1
}
: >"$dir/slo.why"
: >"$dir/slo.ofo"
ring=
while :; do
	sample
	now=$(date +%s)
	echo "$now $d" >>"$dir/slo.ofo"
	trim "$dir/slo.ofo"
	if [ -z "$r" ]; then
		ring=${ring}1
	else
		ring=${ring}0
		echo "$now$r" >>"$dir/slo.why"
		trim "$dir/slo.why"
	fi
	[ ${#ring} -le 300 ] || ring=${ring#?}
	echo "$ring" | fold -w1 >"$dir/slo.ring.tmp" && mv "$dir/slo.ring.tmp" "$dir/slo.ring"
	awk -v pid=$$ -v ts="$(date +%s)" '{ n++; g += $1 } END { printf "window_s=%d good_pct=%.1f ts=%s pid=%d\n", n, 100 * g / n, ts, pid }' \
		"$dir/slo.ring" >"$dir/slo.tmp" && mv "$dir/slo.tmp" "$dir/slo"
	# sleep to the next full second, so 300 samples are 300 s
	sleep "$(date +%N | awk '{ s = 1 - $1 / 1e9; printf "%.3f", (s < 0.05 ? s + 1 : s) }')"
done
