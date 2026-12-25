# What's real vs modelled

Every node is a container. All share the kernel of the lab VM (or your Linux host), and each has its own network
namespace. Each lab's task sheet has its own section with details.

| Area | Real | Modelled or limited |
|---|---|---|
| Stack | Linux routing, ARP, TCP, netns, veth | The "wires" are veth pairs; link speed is whatever the VM gives |
| Impairment | `tc netem` drops and delays packets | Random, independent loss; real loss often comes in bursts; not a real WAN |
| Names (M2) | glibc NSS, dnsmasq, DNS over UDP 53 | One server owns the zone and answers clients; no recursion, DNSSEC or local stub |
| TCP (M3, M4) | Kernel queues, retransmits and counters | Synthetic load with a fixed amount of work |
| MTU (M5) | Path MTU discovery, ICMP, MSS, nftables | A narrow "WAN" is a veth with a lowered MTU, standing in for tunnels, VPNs or PPPoE |
| Firewall (M6) | nftables, conntrack entries, states and timeouts | The kernel's table limit is VM-wide, so the lab uses a per-firewall connection budget instead |
| Fabric (M7) | FRR eBGP, TCP authentication, kernel ECMP | Switches are Linux routers: no ASIC, no BFD, no optics, no route policy |
| Incident (M8) | The same kernel tools and counters | A small network with synthetic faults and a lab monitor |

Numbers you measure (speed, latency) come from the VM and from `netem`, not from real hardware.
