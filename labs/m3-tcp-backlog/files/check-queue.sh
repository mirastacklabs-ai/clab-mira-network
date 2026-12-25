#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-queue: the accept queue limit (Send-Q) of the running m3-srv listener,
# while connections arrive.
# shellcheck source=/dev/null
. /opt/lab/listener.sh
counter() {
	nstat -asz TcpPassiveOpens 2>/dev/null | awk '$1 == "TcpPassiveOpens" { print $2 }'
}

o1=$(counter)
sleep 2
o2=$(counter)
q=$(srv_queue)
if [ -z "$o1" ] || [ -z "$o2" ] || [ "$o2" -le "$o1" ]; then
	echo "no new connections in 2 s: is the client load running?" >&2
	q=NA
fi
printf 'queue=%s' "$q"
