#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-mac: mac_ok=1 when gw_mac in the results file is the MAC that h1 has now
# resolved for the router.
f=/root/results/m1-path.txt
ok=0
saved=$(awk -F= '{ k = tolower($1); gsub(/[ \t\r]/, "", k) } k == "gw_mac" { gsub(/[ \t\r]/, "", $2); v = tolower($2) } END { print v }' "$f" 2>/dev/null)
live=
case "$(ip -o route get 10.0.2.1 2>/dev/null)" in
*"via 10.0.1.254 dev eth1 "*)
	ping -c1 -W1 10.0.1.254 >/dev/null 2>&1 &&
		live=$(ip -j neigh show 10.0.1.254 dev eth1 | jq -r '.[0].lladdr // empty' | tr 'A-F' 'a-f')
	;;
esac
if [ -n "$saved" ] && [ "$saved" = "$live" ]; then
	ok=1
else
	echo "saved=${saved:-none} live=${live:-none}" >&2
fi
printf 'mac_ok=%s' "$ok"
