#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-ecmp: next hops of 10.0.2.0/24 that BGP installed in the kernel, one per spine.
# Both zebra's selected route and the kernel table must agree.
zebra=$(vtysh -c 'show ip route 10.0.2.0/24 json' 2>/dev/null | jq -r '
	[.["10.0.2.0/24"][]? | select(.selected == true and .protocol == "bgp")
	 | .nexthops[]? | select(.fib == true) | .ip] | sort | unique | join(" ")' 2>/dev/null)
kernel=$(ip -j route show 10.0.2.0/24 2>/dev/null | jq -r '
	if length == 1 and .[0].protocol == "bgp"
	then [.[0] | (.nexthops[]?.gateway), .gateway // empty] | sort | unique | join(" ")
	else "" end' 2>/dev/null)
paths=0
for gw in 10.255.1.1 10.255.2.1; do
	case " $zebra " in *" $gw "*) ;; *) continue ;; esac
	case " $kernel " in *" $gw "*) paths=$((paths + 1)) ;; esac
done
echo "zebra=[$zebra] kernel=[$kernel]" >&2
printf 'paths=%s' "$paths"
