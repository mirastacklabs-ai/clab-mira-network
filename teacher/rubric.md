# Linux & DC Networking: rubric

Each lab has four criteria: diagnosis, fix, explanation and evidence in `/root/results`. Levels are cumulative: 0 not
met, 1 pass, 2 merit, 3 distinction. A lab's grade is the lowest level across its criteria.

- A level 1 needs `mira lab check` to pass for the listed checks.
- Levels 2 and 3 are graded by the instructor from the results files and a short spoken or written explanation. Do not
  require extra keys in results files.
- A solution applied with `mira lab solution --apply` earns 0.
- Collect results before `mira lab stop` (see [instructions](instructions.md)).

## M1: `m1-interfaces-routes`

Checks: `t1-gw`, `t1-mac`, `t2-addr`, `t3-ping`, `t3-ttl`.

| Criterion | 1 pass | 2 merit | 3 distinction |
|---|---|---|---|
| Diagnosis | Finds the wrong next hop and r1's missing address | Shows it with `ip route get` and `ip neigh` | Explains why a wrong next hop is a neighbour failure, not a routing error |
| Fix | Both fixed (`t1-gw`, `t2-addr`, `t3-ping`) | Changes only the two wrong items, leaves `eth0` | Traces the reply path as well as the request |
| Explanation | Says what was wrong | Says how an address creates a connected route | Reads the TTL of 63 as one router and describes ARP's states |
| Evidence | `m1-path.txt` on h1 has `gw_mac` and `ttl` (`t1-mac`, `t3-ttl`) | Quotes the output that gave both values | Says why the MAC differs after a redeploy |

## M2: `m2-dns` <!-- confirm at G1 -->

Checks: `t1-resolver`, `t1-conf`, `t2-dnsname`, `t2-layers`, `t3-web`.

| Criterion | 1 pass | 2 merit | 3 distinction |
|---|---|---|---|
| Diagnosis | Finds all the broken layers | Compares `getent`, `dig` and `dig @server` to place each one | Names the order of sources and which file each reads |
| Fix | All five checks pass, no `/etc/hosts` shortcut | Validates the config with `dnsmasq --test` before starting | Says why `sed -i` fails on a mounted file and writes around it safely |
| Explanation | Says why the name failed | Says why `dig` worked while the application failed | Describes the full path from `getaddrinfo` to UDP port 53 |
| Evidence | `m2-dns.txt` on c1 has `nameserver` and `nsswitch_hosts` (`t2-layers`) | Quotes the daemon's own error line | Shows before and after answers for both names |

## M3: `m3-tcp-backlog` <!-- confirm at G1 -->

Checks: `t1-diag`, `t2-queue`, `t2-drops`, `t2-slow`.

| Criterion | 1 pass | 2 merit | 3 distinction |
|---|---|---|---|
| Diagnosis | Finds the drop counter and the queue limit | Reads `ss -ltn` Send-Q and Recv-Q correctly | Explains why the server logs nothing and the client stalls about 1 s |
| Fix | Queue sized, drops stop, load still runs | Changes both limits and restarts the server | Justifies the size from the burst, not just a large number |
| Explanation | Says the queue overflowed | Says the limit is the smaller of backlog and `somaxconn` | Contrasts SYN queue, accept queue and `tcp_syncookies` |
| Evidence | `m3-diag.txt` on sv has `listen_drops` and `queue_limit` (`t1-diag`) | Shows the counter before and after the fix | Shows the SYN retransmits in a capture or the load log |

## M4: `m4-loss-retransmits` <!-- confirm at G1 -->

Checks: `t1-hop`, `t1-retrans`, `t2-clean`, `t2-wan`, `t2-path`.

| Criterion | 1 pass | 2 merit | 3 distinction |
|---|---|---|---|
| Diagnosis | Names the lossy router and interface | Shows the drop counter rising during a transfer | Says why both ends see the same retransmits wherever the loss is |
| Fix | Loss removed, WAN delay kept | Changes one queue only and proves it with a new transfer | Explains netem as an egress queue discipline |
| Explanation | Says packets were lost and resent | Relates loss to `cwnd` and throughput | Contrasts fast retransmit with timeout, and random with bursty loss |
| Evidence | `m4-hop.txt` on h1 has `hop`, `dev`, `retrans` (`t1-hop`, `t1-retrans`) | Gives the resent rate before and after | Lists the counters that ruled out the other hops |

## M5: `m5-mtu-blackhole` <!-- confirm at G1 -->

Checks: `t1-pmtu`, `t1-where`, `t2-big`, `t2-wan`, `t2-hosts`, `t2-h1`.

| Criterion | 1 pass | 2 merit | 3 distinction |
|---|---|---|---|
| Diagnosis | Measures the path MTU and names the router that drops the ICMP | Shows the bisection and the rule counter | Explains the two directions and why r2 matters for the download |
| Fix | Download completes, hosts and WAN MTU untouched | States the trade-off of the chosen fix (ICMP or MSS clamp) | Says which traffic MSS clamping does not help |
| Explanation | Says big packets vanished | Explains the don't-fragment bit and ICMP type 3 code 4 | Explains payload against packet size (28 bytes) and the route cache |
| Evidence | `m5-mtu.txt` on h1 has `path_mtu` and `icmp_dropped_by` (`t1-pmtu`, `t1-where`) | Quotes the `ping -M do` pair that brackets the limit | Shows h2's learned `mtu` after the fix |

## M6: `m6-conntrack-firewall` <!-- confirm at G1 -->

Checks: `t1-web`, `t1-admin`, `t1-policy`, `t2-headroom`, `t2-steady`, `t2-cause`.

| Criterion | 1 pass | 2 merit | 3 distinction |
|---|---|---|---|
| Diagnosis | Finds the one-way rule and the long UDP timeout | Shows it with `tcpdump`, rule counters and `conntrack -L` | Explains why one-way UDP still passed while TCP failed |
| Fix | All six checks pass, policy and port 2222 intact | Edits one rule by handle and removes stale entries | Chooses the timeout from the arithmetic and the telemetry's needs |
| Explanation | Says replies were dropped and the table filled | Says table size is new flows per second times lifetime | Explains `new`, `established`, `related` and why old entries keep their deadline |
| Evidence | `m6-ct.txt` on fw has `udp_timeout_was` (`t2-cause`) | Gives counts before and after | Says how the lab's budget differs from `nf_conntrack_max` |

## M7: `m7-bgp-leaf-spine` <!-- confirm at G1 -->

Checks: `t1-leaf1`, `t2-leaf2`, `t2-auth`, `t3-ecmp`, `t3-ping`, `t3-loop`.

| Criterion | 1 pass | 2 merit | 3 distinction |
|---|---|---|---|
| Diagnosis | Finds all three faults | Uses the notification for one and the TCP layer for the silent one | Explains why a TCP-MD5 mismatch logs no BGP error |
| Fix | Sessions up with passwords, two next hops | Changes only the wrong lines and saves them | Explains why static routes would not be a fix |
| Explanation | Says which parameter was wrong on each | Separates BGP table, zebra selection and kernel FIB | Explains per-flow hashing and `maximum-paths` |
| Evidence | `m7-fabric.txt` on h1 has `spine_as` and `spines_seen` (`t3-loop`) | Shows the traceroutes that reach both spines | Uses the healthy session as a reference in the account |

## M8: `m8-troubleshooting` <!-- confirm at G1 -->

Checks: `t1-dns`, `t2-loss`, `t3-big`, `t3-wan`, `t3-hosts`, `t4-slo`, `t4-report`.

| Criterion | 1 pass | 2 merit | 3 distinction |
|---|---|---|---|
| Diagnosis | Finds all three causes | Records the tool that confirmed each | Shows an order of attack and what was ruled out |
| Fix | All checks pass, WAN MTU and hosts untouched | Verifies each fix before the next | Says what side effects each shortcut would have had |
| Explanation | One cause and fix per symptom | States a mechanism for each, not a symptom | Says why "intermittent" hid the cause, and how to alert on it |
| Evidence | `m8-incident.txt` on c1 has `cause_1`–`cause_3`, `fix_1`–`fix_3` (`t4-report`) | Quotes the measurement behind each cause | Explains the sample conditions from `slo.why` |
