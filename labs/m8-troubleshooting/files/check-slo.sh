#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Reads the SLO monitor's window and takes a live sample.
f=/run/m8/slo
ring=/run/m8/slo.ring

field() {
	awk -v k="$1" '{ for (i = 1; i <= NF; i++) { split($i, a, "="); if (a[1] == k) print a[2] } }' "$f" 2>/dev/null
}

# one sample taken now, with a second try so that one host stall does not decide
live() {
	sh /opt/lab/m8-slo.sh once || sh /opt/lab/m8-slo.sh once
}

# the pid named in $f, when it is the monitor and its heartbeat is less than 5 s old
monitor() {
	p=$(field pid)
	ts=$(field ts)
	case "$p" in '' | *[!0-9]*) return 1 ;; esac
	case "$ts" in '' | *[!0-9]*) return 1 ;; esac
	tr '\0' ' ' 2>/dev/null <"/proc/$p/cmdline" | grep -qE '^((/usr)?/bin/)?(da)?sh /opt/lab/m8-slo\.sh $' &&
		[ $(($(date +%s) - ts)) -lt 5 ] && echo "$p"
}

case "${1:-}" in
monitor)
	monitor >/dev/null
	exit
	;;
live)
	live
	exit
	;;
esac

v=NA
if p=$(monitor) && [ "$(ps -o etimes= -p "$p" | tr -d ' ')" -ge 299 ]; then
	# the monitor may replace the two files between our reads: try again
	for _ in 1 2 3 4 5; do
		share=$(awk '{ n++; g += $1 } END { if (n == 300) printf "%.1f", 100 * g / n }' "$ring" 2>/dev/null)
		if [ -n "$share" ] && [ "$(field window_s)" = 300 ] && [ "$(field good_pct)" = "$share" ]; then
			v=$share
			break
		fi
		sleep 0.3
	done
else
	echo "no SLO monitor with a full window behind $f" >&2
fi
[ "$v" = NA ] || live || v=NA
printf 'slo_good_pct=%s' "$v"
