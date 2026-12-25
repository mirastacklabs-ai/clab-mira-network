#!/bin/sh
# One measurement of an already-started m4 lab, as key=value lines.
# Env: DOCKER (default "docker"), P (container prefix).
set -eu
D=${DOCKER:-docker}
P=${P:-clab-mira-network-m4-loss-retransmits}
$D exec "$P-h1" sh /opt/lab/check-clean.sh probe 2>/dev/null | tr ' ' '\n' | grep '='
printf 'retrans_pct=%s\n' "$($D exec "$P-h1" sh /opt/lab/check-clean.sh 2>/dev/null | cut -d= -f2)"
