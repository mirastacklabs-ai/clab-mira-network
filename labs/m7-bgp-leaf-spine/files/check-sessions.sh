#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# check-sessions.sh <key> <peer> <peer>: how many of the two spine peers are
# Established with AS 65000 and have sent at least one prefix.
key=$1
shift
json=$(vtysh -c 'show bgp summary json' 2>/dev/null)
up=0
for p in "$@"; do
	got=$(echo "$json" | jq -r --arg p "$p" '.ipv4Unicast.peers[$p] // {} | "\(.state) \(.remoteAs) \(.pfxRcd)"' 2>/dev/null)
	echo "$p: ${got:-no data}" >&2
	ok=$(echo "$json" | jq -r --arg p "$p" '.ipv4Unicast.peers[$p] // {} | .state == "Established" and .remoteAs == 65000 and (.pfxRcd // 0) >= 1' 2>/dev/null)
	[ "$ok" = true ] && up=$((up + 1))
done
printf '%s=%s' "$key" "$up"
