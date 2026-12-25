# SPDX-License-Identifier: Apache-2.0
# tel_packets: packets counted by the rule that accepts new telemetry flows.
# shellcheck shell=sh
tel_packets() {
	{
		nft -j list chain inet filter forward
		nft -j list counters table inet filter
	} 2>/dev/null | jq -rs '
		[.[].nftables[]] as $o
		| [$o[] | .rule? // empty
			| .expr
			| select(any(.[]; has("accept")))
			| select(any(.[]; .match?.left.payload.field? == "dport" and .match.right == 5140))
			| select(any(.[]; .match?.left.ct.key? == "state" and (.match.right | tostring | test("new"))))
			| .[] | .counter? // empty
			| if type == "string" then . as $n | $o[] | .counter? // empty | select(.name == $n) | .packets
			  else .packets end]
		| add // empty'
}

# ct_entries: live conntrack entries; listing first drops the expired ones.
ct_entries() {
	conntrack -L >/dev/null 2>&1
	conntrack -C
}
