#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Verifies the incident report and the health of the service.
f=/root/results/m8-incident.txt
ring=/run/m8/slo.ring
ok=0

# the value of key $1, any case, spaces around it ignored
val() {
	awk -v want="$1" '{ i = index($0, "="); if (!i) next
		k = tolower(substr($0, 1, i - 1)); gsub(/[ \t\r]/, "", k)
		if (k == want) v = substr($0, i + 1) } END { gsub(/^[ \t]+|[ \t\r]+$/, "", v); print tolower(v) }' "$f" 2>/dev/null
}
c1=$(val cause_1)
c2=$(val cause_2)
c3=$(val cause_3)
is() {
	echo "$1" | grep -qE "$2"
}
# each of the three subjects in a different cause line
subjects() {
	is "$1" 'resolv|nameserver' && is "$2" 'loss|netem' && is "$3" 'mtu|icmp'
}
named() {
	subjects "$c1" "$c2" "$c3" || subjects "$c1" "$c3" "$c2" || subjects "$c2" "$c1" "$c3" ||
		subjects "$c2" "$c3" "$c1" || subjects "$c3" "$c1" "$c2" || subjects "$c3" "$c2" "$c1"
}
fixes=1
for k in fix_1 fix_2 fix_3; do
	[ -n "$(val "$k")" ] || fixes=0
done

if [ ! -r "$f" ]; then
	echo "no $f yet" >&2
elif ! { named && [ "$fixes" = 1 ]; }; then
	echo "$f needs cause_1..3 naming all three causes, and fix_1..3" >&2
elif ! sh /opt/lab/check-slo.sh monitor; then
	echo "the SLO monitor is not running" >&2
elif [ "$(tail -n 60 "$ring" 2>/dev/null | grep -c '^1$')" -lt 45 ]; then
	echo "the service is not healthy: see /run/m8/slo.why" >&2
elif ! sh /opt/lab/check-slo.sh live; then
	echo "the service is not healthy now" >&2
else
	ok=1
fi
printf 'report_ok=%s' "$ok"
