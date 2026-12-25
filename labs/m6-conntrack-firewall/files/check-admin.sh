#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-admin: admin_blocked=1 when the path to the server works (port 8080 answers)
# and a connect to port 2222 is dropped or rejected.
ok=0
rules=$(ip -4 rule show | tr -s ' \t' ' ' | sed 's/ $//')
if [ "$rules" != "$(printf '0: from all lookup local\n32766: from all lookup main\n32767: from all lookup default')" ]; then
	echo "cl has extra routing policy rules" >&2
	route=
else
	route=$(ip -o route get 10.0.2.1 2>/dev/null)
fi
case "$route" in
*"via 10.0.1.254 dev eth1 "*)
	# both probes are bound to eth1, so nothing can answer another way
	if ! socat -u /dev/null TCP:10.0.2.1:8080,connect-timeout=2,so-bindtodevice=eth1 >/dev/null 2>&1; then
		echo "port 8080 does not answer, so a silent port 2222 proves nothing" >&2
	elif out=$(socat -u /dev/null TCP:10.0.2.1:2222,connect-timeout=2,so-bindtodevice=eth1 2>&1); then
		echo "port 2222 accepts connections" >&2
	else
		case "$out" in
		*"timed out"* | *refused* | *reset* | *"No route to host"* | *unreachable*) ok=1 ;;
		*) echo "port 2222: $out" >&2 ;;
		esac
	fi
	;;
*) echo "10.0.2.1 is not reached through 10.0.1.254" >&2 ;;
esac
printf 'admin_blocked=%s' "$ok"
