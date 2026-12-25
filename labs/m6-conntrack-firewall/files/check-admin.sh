#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-admin: admin_blocked=1 when the path to the server works (port 8080 answers)
# and a connect to port 2222 is silently dropped.
ok=0
case "$(ip -o route get 10.0.2.1 2>/dev/null)" in
*"via 10.0.1.254 dev eth1 "*)
	if ! nc -z -w 2 10.0.2.1 8080 >/dev/null 2>&1; then
		echo "port 8080 does not answer, so a silent port 2222 proves nothing" >&2
	else
		out=$(nc -v -z -w 2 10.0.2.1 2222 2>&1)
		case "$out" in
		*"timed out"*) ok=1 ;;
		*) echo "port 2222: $out" >&2 ;;
		esac
	fi
	;;
*) echo "10.0.2.1 is not reached through 10.0.1.254" >&2 ;;
esac
printf 'admin_blocked=%s' "$ok"
