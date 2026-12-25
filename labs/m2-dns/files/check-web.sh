#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-web: web_ok=1 when web.lab.internal resolves to web1 from the lab resolver
# alone (no /etc/hosts entry), getent and dig agree, and the page is served over
# eth2.
ok=0
got=$(getent hosts web.lab.internal | awk '{ print $1 }')
ans=$(dig +short +time=1 +tries=1 web.lab.internal 2>&1)
ns=$(awk '$1 == "nameserver" { print $2; exit }' /etc/resolv.conf)
route=$(ip -o route get 10.0.80.80 2>/dev/null)
case "$(ip -o route get 10.0.53.53 2>/dev/null)" in
"10.0.53.53 dev eth1 "*) eth1=1 ;;
*) eth1=0 ;;
esac
if tr '\r\f\v' '   ' </etc/hosts | awk '{ sub(/#.*/, ""); for (i = 2; i <= NF; i++) { n = tolower($i); sub(/\.$/, "", n); if (n == "web.lab.internal") f = 1 } } END { exit !f }'; then
	echo "/etc/hosts has an entry for web.lab.internal" >&2
elif [ "$eth1" != 1 ]; then
	echo "10.0.53.53 is not reached over eth1" >&2
elif [ "$ns" != 10.0.53.53 ]; then
	echo "first nameserver: ${ns:-none}" >&2
elif [ "$got" != 10.0.80.80 ] || [ "$ans" != 10.0.80.80 ]; then
	echo "getent=${got:-none} dig=${ans:-none}" >&2
else
	case "$route" in
	"10.0.80.80 dev eth2 "*)
		body=$(curl -fsS --noproxy '*' --max-time 3 http://web.lab.internal:8080/)
		case "$body" in "m2-web ok"*) ok=1 ;; *) echo "body: $body" >&2 ;; esac
		;;
	*) echo "route: $route" >&2 ;;
	esac
fi
printf 'web_ok=%s' "$ok"
