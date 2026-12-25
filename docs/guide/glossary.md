# Glossary

| Term | Meaning |
|---|---|
| Accept queue | Finished TCP connections waiting for `accept()` |
| ARP | Finds the MAC address for an IPv4 address on the local link |
| AS | Autonomous system, identified by a number in BGP |
| Backlog | The queue size a program asks for in `listen()` |
| BGP, eBGP | Border Gateway Protocol; eBGP runs between different AS numbers |
| Blackhole | Traffic dropped without any error reaching the sender |
| conntrack | The kernel's table of tracked flows |
| Connected route | A route created by an interface address |
| cwnd | TCP congestion window: how much may be in flight |
| ECMP | Several equal next hops, one chosen per flow |
| FIB | The kernel's forwarding table |
| FRR | Free Range Routing: the `zebra`, `bgpd` and other routing daemons |
| ICMP | IP's error and control messages, used by `ping` |
| Leaf, spine | Edge and core switches of a two-tier fabric |
| MSS | Largest TCP payload per segment, agreed in the handshake |
| MTU, path MTU | Largest packet on a link; smallest of those along a path |
| Neighbour | An adjacent address with a known (or sought) MAC |
| netns | Network namespace: a separate network stack |
| netem | A `tc` qdisc that adds delay, loss and more |
| Next hop | The adjacent router a packet is sent to |
| nsswitch | Configuration that orders lookup sources |
| qdisc | Queueing discipline on an interface's outgoing side |
| Resolver | The DNS server a client asks |
| Retransmit | Data sent again because it was not acknowledged |
| SLO | Service level objective, a measurable target |
| SYN, SYN-ACK, ACK | The three steps that open a TCP connection |
| TTL | A hop limit, lowered by each router |
| veth | A pair of virtual Ethernet interfaces, the lab's "cables" |
