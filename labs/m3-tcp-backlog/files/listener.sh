#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Sourced by the checks. srv_queue prints the Send-Q of the one listener on
# 10.0.3.2:8080 when the process that owns it runs m3-srv, else NA.
srv_queue() {
	lines=$(ss -ltnpH 'src 10.0.3.2:8080')
	pid=$(echo "$lines" | sed -n 's/.*pid=\([0-9]*\),.*/\1/p')
	if [ "$(echo "$lines" | grep -c .)" = 1 ] &&
		[ "$(readlink "/proc/${pid:-none}/exe")" = /usr/local/bin/m3-srv ]; then
		echo "$lines" | awk '{ print $3 }'
	else
		echo "no single m3-srv listener on 10.0.3.2:8080" >&2
		echo NA
	fi
}
