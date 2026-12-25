#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-steady: ct_growth_6s=<change of the entry count over 6 s of telemetry>.
# shellcheck source=/dev/null
. /opt/lab/telemetry.sh
g=NA
# a second sample before giving up
for _ in 1 2; do
	a=$(tel_packets)
	n1=$(ct_entries)
	sleep 6
	n2=$(ct_entries)
	b=$(tel_packets)
	echo "telemetry ${a:-none} -> ${b:-none}; entries $n1 -> $n2" >&2
	if [ -n "$a" ] && [ -n "$b" ] && [ $((b - a)) -ge 60 ]; then
		g=$((n2 - n1))
		break
	fi
done
printf 'ct_growth_6s=%s' "$g"
