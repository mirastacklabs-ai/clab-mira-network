#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-headroom: ct_count=<entries> while telemetry is still being accepted.
# shellcheck source=/dev/null
. /opt/lab/telemetry.sh
a=$(tel_packets)
sleep 2
b=$(tel_packets)
n=$(ct_entries)
if [ -z "$a" ] || [ -z "$b" ] || [ $((b - a)) -lt 20 ]; then
	echo "telemetry rule: ${a:-none} -> ${b:-none} packets in 2 s; entries=$n" >&2
	n=NA
fi
printf 'ct_count=%s' "$n"
