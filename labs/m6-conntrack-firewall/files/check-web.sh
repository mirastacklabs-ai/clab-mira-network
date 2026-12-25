#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-web: web_ok=1 when cl gets the server's page through the router.
ok=0
case "$(ip -o route get 10.0.2.1 2>/dev/null)" in
*"via 10.0.1.254 dev eth1 "*)
	# the socket is bound to eth1: a reply that comes back another way is lost
	body=$(curl -fsS --interface if!eth1 --max-time 3 http://10.0.2.1:8080/)
	case "$body" in
	"m6-web ok"*) ok=1 ;;
	esac
	;;
*) echo "10.0.2.1 is not reached through 10.0.1.254" >&2 ;;
esac
printf 'web_ok=%s' "$ok"
