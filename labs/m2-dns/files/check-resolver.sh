#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-resolver: resolver_ok=1 when the server at 10.0.53.53, reached over the
# link to dns1, answers api.lab.internal.
ok=0
case "$(ip -o route get 10.0.53.53 2>/dev/null)" in
"10.0.53.53 dev eth1 "*)
	ans=$(dig +short +time=1 +tries=1 @10.0.53.53 api.lab.internal 2>&1)
	if [ "$ans" = 10.0.80.81 ]; then ok=1; else echo "dig: $ans" >&2; fi
	;;
*) echo "10.0.53.53 is not reached over eth1" >&2 ;;
esac
printf 'resolver_ok=%s' "$ok"
