#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Whether r2 sends ICMP unreachable errors to c1.
ok=1
ping -c1 -W1 10.0.2.254 >/dev/null 2>&1 || {
	echo "r2 does not answer" >&2
	ok=0
}
# a closed port of r2 (port unreachable), then an unused address behind r2 (host unreachable)
for t in "1 10.0.2.254" "5 10.0.2.77"; do
	out=$(dig +time="${t%% *}" +tries=1 -p 9 @"${t#* }" probe 2>&1)
	case "$out" in
	*"timed out"*) ;;
	*)
		echo "an ICMP error came back for ${t#* }: $(echo "$out" | grep -iE 'refused|unreachable' | head -n1)" >&2
		ok=0
		;;
	esac
done
printf 'edge_ok=%s' "$ok"
