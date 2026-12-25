#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-dnsname: api_ok=1 when getent and dig both resolve api.lab.internal through
# the lab resolver named first in resolv.conf, with no /etc/hosts entry.
ok=0
ns=$(awk '$1 == "nameserver" { print $2; exit }' /etc/resolv.conf)
got=$(getent hosts api.lab.internal | awk '{ print $1 }')
ans=$(dig +short +time=1 +tries=1 api.lab.internal 2>&1)
case "$(ip -o route get 10.0.53.53 2>/dev/null)" in
"10.0.53.53 dev eth1 "*) eth1=1 ;;
*) eth1=0 ;;
esac
if tr '\r\f\v' '   ' </etc/hosts | awk '{ sub(/#.*/, ""); for (i = 2; i <= NF; i++) { n = tolower($i); sub(/\.$/, "", n); if (n == "api.lab.internal") f = 1 } } END { exit !f }'; then
	echo "/etc/hosts has an entry for api.lab.internal" >&2
elif [ "$eth1" != 1 ]; then
	echo "10.0.53.53 is not reached over eth1" >&2
elif [ "$ns" != 10.0.53.53 ]; then
	echo "first nameserver: ${ns:-none}" >&2
elif [ "$got" = 10.0.80.81 ] && [ "$ans" = 10.0.80.81 ]; then
	ok=1
else
	echo "getent=${got:-none} dig=${ans:-none}" >&2
fi
printf 'api_ok=%s' "$ok"
