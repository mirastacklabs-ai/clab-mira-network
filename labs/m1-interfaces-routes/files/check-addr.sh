#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t2-addr: addr_ok=1 when r1's eth2 carries the gateway address of h2's subnet
# and r1 routes to h2 out of eth2.
ok=0
if ip -j addr show dev eth2 | jq -e 'any(.[0].addr_info[]?; .local == "10.0.2.254" and .prefixlen == 24)' >/dev/null; then
	case "$(ip -o route get 10.0.2.1 2>/dev/null)" in
	*" dev eth2 "*) ok=1 ;;
	*) echo "10.0.2.1 is not routed out of eth2" >&2 ;;
	esac
else
	echo "eth2 lacks the address" >&2
fi
printf 'addr_ok=%s' "$ok"
