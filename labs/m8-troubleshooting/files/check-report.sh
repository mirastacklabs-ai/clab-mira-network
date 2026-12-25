#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t4-report: the file names all three causes and fixes, and the monitor saw at least 45 good
# samples in the last 60, so a file written without the fixes does not pass.
f=/root/results/m8-incident.txt
ring=/run/m8/slo.ring
ok=0

# the value of key $1, any case, spaces around it ignored
val() {
	awk -v want="$1" '{ i = index($0, "="); if (!i) next
		k = tolower(substr($0, 1, i - 1)); gsub(/[ \t\r]/, "", k)
		if (k == want) v = substr($0, i + 1) } END { gsub(/^[ \t]+|[ \t\r]+$/, "", v); print tolower(v) }' "$f" 2>/dev/null
}
causes=$(for k in cause_1 cause_2 cause_3; do val "$k"; done)
named() {
	echo "$causes" | grep -qE "$1"
}
fixes=1
for k in fix_1 fix_2 fix_3; do
	[ -n "$(val "$k")" ] || fixes=0
done

if [ ! -r "$f" ]; then
	echo "no $f yet" >&2
elif ! { named 'resolv|nameserver' && named 'loss|netem' && named 'mtu|icmp' && [ "$fixes" = 1 ]; }; then
	echo "$f needs cause_1..3 naming all three causes, and fix_1..3" >&2
elif ! sh /opt/lab/check-slo.sh monitor; then
	echo "the SLO monitor is not running" >&2
elif [ "$(tail -n 60 "$ring" 2>/dev/null | grep -c '^1$')" -lt 45 ]; then
	echo "the service is not healthy: see /run/m8/slo.why" >&2
else
	ok=1
fi
printf 'report_ok=%s' "$ok"
