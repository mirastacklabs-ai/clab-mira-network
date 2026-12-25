#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-policy: policy_ok=1 when the forward chain of inet filter drops by default,
# starts with the connection budget, and accepts only by ct state or port.
ok=0
if nft -j list chain inet filter forward 2>/dev/null | jq -e '
	(.nftables | map(.chain? // empty) | any(.hook == "forward" and .type == "filter" and .policy == "drop"))
	and (.nftables | map(.rule? // empty) as $r
		| ($r[0].expr // []) as $first
		| any($first[]; ."ct count"? != null and ."ct count".inv == true and ."ct count".val >= 1024)
		and any($first[]; has("drop"))
		and all($first[] | .match? // empty; .left.ct.key? == "state")
		and all($r[]; (.expr | any(has("jump") or has("goto")) | not))
		and all($r[] | select(.expr | any(has("accept")));
			any(.expr[]; .match?.left.ct.key? == "state" or .match?.left.payload.field? == "dport")))
' >/dev/null; then
	ok=1
else
	echo "forward chain: need hook forward, policy drop, the budget rule first, accept only by ct state or port" >&2
fi
printf 'policy_ok=%s' "$ok"
