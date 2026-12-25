#!/bin/sh
# One measurement of an already-started m3 lab, as key=value lines.
# Env: DOCKER (default "docker"; on the Mac "docker --context colima-mira"), P (container prefix).
set -eu
D=${DOCKER:-docker}
P=${P:-clab-mira-network-m3-tcp-backlog}
err=$(mktemp)
trap 'rm -f "$err"' EXIT
printf 'queue=%s\n' "$($D exec "$P-sv" sh -c "ss -ltnH 'src 10.0.3.2:8080' | awk '{print \$3}'")"
printf 'queue_check=%s\n' "$($D exec "$P-sv" sh /opt/lab/check-queue.sh 2>/dev/null | cut -d= -f2)"
printf 'drops_5s=%s\n' "$($D exec "$P-sv" sh /opt/lab/check-drops.sh 2>"$err" | cut -d= -f2)"
sed -n 's/^accepted=\([0-9]*\) passive_opens=[0-9]* listen_drops=\([0-9]*\) recvq_peak=\([0-9]*\) .*/accepted_5s=\1\ndrops_raw_5s=\2\nrecvq_peak=\3/p' "$err"
printf 'slow_5s=%s\n' "$($D exec "$P-cl" sh /opt/lab/check-slow.sh 2>/dev/null | cut -d= -f2)"
