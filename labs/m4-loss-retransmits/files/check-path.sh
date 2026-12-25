#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-path: path_ok=1 when r2 forwards between its two lab links and nothing on
# it is set to discard, corrupt or duplicate packets.
ok=1
fail() {
	echo "$*" >&2
	ok=0
}

rules4=$(ip -4 rule show | tr -s ' \t' ' ')
default_rules='0: from all lookup local
32766: from all lookup main
32767: from all lookup default'
[ "$rules4" = "$default_rules" ] || fail "policy rules added: $rules4"

q=$(tc -j qdisc show)
echo "$q" | jq -e '[.[] | select(.kind == "netem") | .options | to_entries[]
	| select(.key | startswith("loss") or . == "corrupt" or . == "duplicate") | .value
	| if type == "object" then (.loss // .corrupt // .duplicate // 1) else . end
	| select(. > 0)] | length == 0' >/dev/null || fail "netem: $q"

for dev in $(ip -o link show | awk -F': ' '{ split($2, a, "@"); print a[1] }'); do
	for where in root ingress egress; do
		f=$(tc filter show dev "$dev" "$where" 2>/dev/null)
		echo "$f" | grep -qwE 'drop|shot' && fail "tc filter on $dev $where: $f"
	done
done

rules=$(nft list ruleset 2>/dev/null)
echo "$rules" | grep -qwE 'drop|reject' && fail "nft: $rules"

[ "$(cat /proc/sys/net/ipv4/ip_forward)" = 1 ] || fail "ip_forward is off"
r=$(ip -o route get 10.0.2.1 from 10.0.1.1 iif eth1 2>&1)
case "$r" in
*" via "*) fail "to h2: $r" ;;
*" dev eth2 "*) ;;
*) fail "to h2: $r" ;;
esac
r=$(ip -o route get 10.0.1.1 from 10.0.2.1 iif eth2 2>&1)
case "$r" in
*" via 10.255.0.0 dev eth1 "*) ;;
*) fail "to h1: $r" ;;
esac
dg=$(nstat -asz IpForwDatagrams 2>/dev/null | awk '$1 == "IpForwDatagrams" { print $2 }')
[ "${dg:-0}" -gt 0 ] || fail "nothing forwarded yet"

printf 'path_ok=%s' "$ok"
