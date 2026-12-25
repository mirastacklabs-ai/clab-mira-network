#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-queue: the accept queue limit (Send-Q) of the running m3-srv listener,
# while connections arrive.
counter() {
	nstat -asz TcpPassiveOpens 2>/dev/null | awk '$1 == "TcpPassiveOpens" { print $2 }'
}

o1=$(counter)
sleep 2
o2=$(counter)
line=$(ss -ltnpH 'sport = :8080' | grep '"m3-srv"' | head -n1)
q=$(echo "$line" | awk '{ print $3 }')
if [ -z "$q" ]; then
	echo "no m3-srv listener on port 8080" >&2
	q=NA
elif [ "$o2" -le "$o1" ]; then
	echo "no new connections in 2 s: is the client load running?" >&2
	q=NA
fi
printf 'queue=%s' "$q"
