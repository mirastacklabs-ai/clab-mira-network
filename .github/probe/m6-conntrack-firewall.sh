#!/bin/sh
# One measurement of an already-started m6 lab, as key=value lines.
# Env: DOCKER (default "docker"), P (container prefix), STATE (broken|fixed).
set -eu
D=${DOCKER:-docker}
P=${P:-clab-mira-network-m6-conntrack-firewall}
fw="$P-fw"
if [ "${STATE:-broken}" = broken ]; then
	printf 'ct_raw=%s\n' "$($D exec "$fw" conntrack -C 2>/dev/null || echo NA)"
	$D exec "$fw" sh -c 'conntrack -D -p udp >/dev/null 2>&1' || true
fi
printf 'ct_count=%s\n' "$($D exec "$fw" sh /opt/lab/check-headroom.sh 2>/dev/null | cut -d= -f2)"
printf 'ct_growth_6s=%s\n' "$($D exec "$fw" sh /opt/lab/check-steady.sh 2>/dev/null | cut -d= -f2)"
