#!/bin/sh
# One measurement of an already-started m8 lab, as key=value lines.
# Env: DOCKER (default "docker"), P (container prefix). The SLO values need the
# monitor to have run a full 300 s window in the state being measured.
set -eu
D=${DOCKER:-docker}
P=${P:-clab-mira-network-m8-troubleshooting}
c1="$P-c1"
printf 'dns=%s\n' "$($D exec "$c1" sh /opt/lab/check-dns.sh 2>/dev/null | tr ' ' ',')"
printf 'loss=%s\n' "$($D exec "$c1" sh /opt/lab/check-loss.sh 2>/dev/null | tr ' ' ',')"
printf 'slo=%s\n' "$($D exec "$c1" sh /opt/lab/check-slo.sh 2>/dev/null)"
printf 'slo_file=%s\n' "$($D exec "$c1" sh -c 'tr "\n" " " </run/m8/slo 2>/dev/null')"
printf 'ofo_max=%s\n' "$($D exec "$c1" sh -c "awk '{ if (\$2+0 > m) m = \$2+0 } END { print m+0 }' /run/m8/slo.ofo 2>/dev/null")"
printf 'ofo_samples=%s\n' "$($D exec "$c1" sh -c 'wc -l </run/m8/slo.ofo 2>/dev/null')"
