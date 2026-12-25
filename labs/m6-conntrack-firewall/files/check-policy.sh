#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-policy: policy_ok=1 when the forward chain of inet filter drops by default,
# starts with the connection budget, and accepts only replies (ct state
# established/related) or new connections to one of the two service ports.
ok=0
# nothing may copy or forward packets around the forward hook
if nft -j list ruleset 2>/dev/null | jq -e '
	(any(.. | objects; has("dup") or has("fwd")) | not)
	and (any(.nftables[] | .table? // empty; .family == "netdev") | not)
' >/dev/null && nft -j list chain inet filter forward 2>/dev/null | jq -e '
	def states: .right
		| if type == "string" then [.]
		  elif type == "array" then .
		  elif type == "object" and has("set") then .set
		  else [] end;
	def good:
		[.expr[] | .match? // empty] as $m
		| [$m[] | select(.left.ct.key? == "state" and (.op == "==" or .op == "in")) | states] as $s
		| any($s[]; length > 0 and all(.[]; . == "established" or . == "related"))
		  or (any($s[]; . == ["new"])
		      and any($m[]; .left.payload.field? == "dport" and .op == "==" and (.right == 8080 or .right == 5140)));
	(.nftables | map(.chain? // empty) | any(.hook == "forward" and .type == "filter" and .policy == "drop"))
	and (.nftables | map(.rule? // empty) as $r
		| ($r[0].expr // []) as $first
		| any($first[]; ."ct count"? != null and ."ct count".inv == true and ."ct count".val == 1024)
		and any($first[]; has("drop"))
		and ([$first[] | .match? // empty] | length > 0
		     and all(.[]; .left.ct.key? == "state" and (.op == "==" or .op == "in") and states == ["new"]))
		and all($r[]; any(.expr | .. | objects; has("jump") or has("goto") or has("vmap") or has("queue")) | not)
		and all($r[] | select(any(.expr | .. | objects; has("accept"))); good))
' >/dev/null; then
	ok=1
else
	echo "forward chain: need hook forward, policy drop, the budget rule first, and only narrow accept rules" >&2
fi
printf 'policy_ok=%s' "$ok"
