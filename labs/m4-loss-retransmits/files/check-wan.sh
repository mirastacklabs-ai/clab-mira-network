#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-wan: wan_ok=1 when r1's eth2 still adds its delay (netem at the root,
# 1 ms or more) and drops nothing, and r1 still sends h1's packets for h2 over it.
ok=0
rules4=$(ip -4 rule show | tr -s ' \t' ' ')
default_rules='0: from all lookup local
32766: from all lookup main
32767: from all lookup default'
route=$(ip -o route get 10.0.2.1 from 10.0.1.1 iif eth1 2>&1)
q=$(tc -j qdisc show dev eth2)
if echo "$q" | jq -e 'any(.[]; .kind == "netem" and .root == true
	and ((.options.delay.delay // 0) >= 0.001)
	and (([.options | to_entries[] | select(.key | startswith("loss")) | .value
		| if type == "object" then (.loss // 1) else 1 end] | map(select(. > 0)) | length) == 0))' >/dev/null; then
	case "$route" in
	*" via 10.255.0.1 dev eth2 "*) ok=1 ;;
	*) echo "to h2: $route" >&2 ;;
	esac
else
	echo "$q" >&2
fi
if [ "$rules4" != "$default_rules" ]; then
	echo "policy rules added: $rules4" >&2
	ok=0
fi
printf 'wan_ok=%s' "$ok"
