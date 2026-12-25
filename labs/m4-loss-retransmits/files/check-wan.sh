#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-wan: wan_ok=1 when r1's eth2 still adds its delay (netem at the root,
# 1 ms or more) and drops nothing.
ok=0
q=$(tc -j qdisc show dev eth2)
if echo "$q" | jq -e 'any(.[]; .kind == "netem" and .root == true
	and ((.options.delay.delay // 0) >= 0.001)
	and (([.options | to_entries[] | select(.key | startswith("loss")) | .value
		| if type == "object" then (.loss // 1) else 1 end] | map(select(. > 0)) | length) == 0))' >/dev/null; then
	ok=1
else
	echo "$q" >&2
fi
printf 'wan_ok=%s' "$ok"
