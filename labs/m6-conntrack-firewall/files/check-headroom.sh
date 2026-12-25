#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-headroom: ct_count=<entries> while telemetry is still being accepted.
# shellcheck source=/dev/null
. /opt/lab/telemetry.sh
n=NA
# a second sample before giving up
for _ in 1 2; do
	a=$(tel_packets)
	sleep 2
	b=$(tel_packets)
	c=$(ct_entries)
	if [ -n "$a" ] && [ -n "$b" ] && [ $((b - a)) -ge 20 ]; then
		n=$c
		break
	fi
	echo "telemetry rule: ${a:-none} -> ${b:-none} packets in 2 s; entries=$c" >&2
done
printf 'ct_count=%s' "$n"
