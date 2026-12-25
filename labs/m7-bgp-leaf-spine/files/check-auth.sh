#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-auth: auth_kept=1 when both of leaf2's spine neighbours, in the default BGP instance,
# carry a password (on the neighbour or its peer group), and the session to spine1 is
# Established with authentication on it.
cfg=$(vtysh -c 'show running-config' 2>/dev/null | awk '
	/^router bgp [0-9]+[ \t]*$/ { on = 1; next }
	/^[^ ]/ { on = 0 }
	on')
kept=0
for p in 10.255.3.1 10.255.4.1; do
	group=$(echo "$cfg" | awk -v p="$p" '$1 == "neighbor" && $2 == p && $3 == "peer-group" { print $4; exit }')
	if echo "$cfg" | awk -v p="$p" -v g="$group" '$1 == "neighbor" && ($2 == p || (g != "" && $2 == g)) && $3 == "password" && $4 != "" { f = 1 } END { exit !f }'; then
		kept=$((kept + 1))
	else
		echo "$p: no password" >&2
	fi
done
live=$(vtysh -c 'show bgp neighbors 10.255.3.1 json' 2>/dev/null |
	jq -r '.["10.255.3.1"] | "\(.bgpState) \(.authenticationEnabled)"' 2>/dev/null)
ok=0
if [ "$kept" = 2 ] && [ "$live" = "Established 1" ]; then
	ok=1
else
	echo "passwords=$kept spine1 session: ${live:-no data}" >&2
fi
printf 'auth_kept=%s' "$ok"
