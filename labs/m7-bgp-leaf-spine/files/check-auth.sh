#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-auth: auth_kept=1 when both of leaf2's spine neighbours still carry a TCP-MD5
# password, set on the neighbour itself or on its peer group.
cfg=$(vtysh -c 'show running-config' 2>/dev/null)
kept=0
for p in 10.255.3.1 10.255.4.1; do
	group=$(echo "$cfg" | awk -v p="$p" '$1 == "neighbor" && $2 == p && $3 == "peer-group" { print $4; exit }')
	if echo "$cfg" | awk -v p="$p" -v g="$group" '$1 == "neighbor" && ($2 == p || (g != "" && $2 == g)) && $3 == "password" && $4 != "" { f = 1 } END { exit !f }'; then
		kept=$((kept + 1))
	else
		echo "$p: no password" >&2
	fi
done
ok=0
[ "$kept" = 2 ] && ok=1
printf 'auth_kept=%s' "$ok"
