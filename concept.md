# clab-mira-network — Engineering Plan

## 1. Purpose

Containerlab labs for Linux and data-centre networking: L2/L3, DNS, TCP,
MTU, netfilter/conntrack and BGP fabrics, taught by fixing faults.
It is the networking prerequisite for clab-mira-rdma.

## 2. Outcomes

- Trace a packet: interface → route → ARP → wire
- Debug DNS end to end (nsswitch, resolv.conf, resolver)
- Read TCP state, retransmits and backlog with ss and tcpdump
- Diagnose MTU blackholes and conntrack exhaustion
- Build and troubleshoot a BGP leaf-spine fabric with FRR

## 3. Real vs Modelled

| Real | Modelled / Limited |
|---|---|
| Linux network stack, netns, veth, tc, nftables, conntrack | Link speed (veth, VM-bound) |
| FRR (BGP/OSPF), tcpdump, ss, dig | ASIC behaviour, optics |
| tc netem loss/delay/reorder | WAN conditions |

## 4. Depends On

- mira-lab-core >= C2
- Reuses the topodash overlay where FRR nodes export interface counters (needs core F5)
- FRR is already used in clab-mira-rdma m10 (`labs/m10-troubleshooting/frr`): reuse its image and config patterns

## 5. course.yaml

```yaml
id: network
title: Linux & DC Networking
requires: [compute]
vm: {profile: default}
teacher: teacher/instructions.md
show_allowlist: ["ip addr", "ip route", "ip neigh", "ss -tanpi", "tc -s qdisc show",
                 "nft list ruleset", "conntrack -S", "vtysh -c show bgp summary", "dig"]
telemetry: {exporters: [host], dashboards: dashboards/}
```

## 6. Lab Catalog

| Folder | Module | Title | Level | Fault (topology `exec:`) | Key checks |
|---|---|---|---|---|---|
| m1-interfaces-routes | M1 | Interfaces, routes, ARP | L1 | Wrong default route / missing IP | End-to-end ping |
| m2-dns | M2 | DNS resolution path | L2 | Broken resolv.conf / nsswitch / resolver down | `getent hosts` + app lookup |
| m3-tcp-backlog | M3 | TCP handshake & backlog | L2 | Tiny SYN backlog + client flood | Connections accepted; no listen drops |
| m4-loss-retransmits | M4 | Loss & retransmits | L2 | tc netem loss on one hop | Lossy hop saved; retransmits drop after fix |
| m5-mtu-blackhole | M5 | MTU blackhole | L3 | Smaller MTU + ICMP frag-needed dropped | Large transfer succeeds |
| m6-conntrack-firewall | M6 | conntrack & nftables | L3 | Table full / wrong rule | Traffic flows; table sized |
| m7-bgp-leaf-spine | M7 | BGP leaf-spine | L3 | ASN / password / timer mismatch | All sessions Established; ECMP |
| m8-troubleshooting | M8 | Incident: intermittent timeouts | L4 | m2 + m4 + m5 combined | All health checks pass 5 min |

## 7. Telemetry

Host exporter: interface counters, TCP retransmits, listen drops, conntrack count.
Topology overlay: generalise topodash from `mira_port_*` to host/FRR interface counters (core F5).

## 8. Milestones

| Milestone | Scope | Exit criteria |
|---|---|---|
| W0 | Repo, course.yaml, m1, m2 | Smoke green |
| W1 | m3, m4, m5 | Checks stable 10/10 |
| W2 | m6, m7 | FRR multi-arch image in CI |
| W3 | m8 | Solution replay passes |
| W4 | Instructor kit; link into clab-mira-rdma as `requires: [network]` | — |

## 9. Risks

| Risk | Mitigation |
|---|---|
| Overlap with clab-mira-rdma fabric labs | Network = L3/TCP foundations; RDMA = lossless/congestion. Shared FRR image only |
| tcpdump/nft need capabilities | NET_ADMIN/NET_RAW in topology defaults |
| Allowlist entries with spaces/args | Core F4 must match full argv, like `guard.go` does today |
