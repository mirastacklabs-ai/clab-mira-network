# M1: Interfaces, routes and ARP

## The idea

To send a packet, a host answers three questions.

1. **Which route matches?** The most specific prefix wins. An address on an interface creates a *connected* route for
   its subnet; other destinations need a route with a next hop, often the default route.
2. **What is the next hop's MAC address?** IPv4 asks the link with ARP and keeps the answer in the neighbour table.
3. **What goes on the wire?** An Ethernet frame to that MAC, carrying the IP packet.

A router repeats this for every packet it forwards and lowers the TTL by one. The reply needs its own route back.

## Tools

```sh
# alpha
ip -br link                        # interfaces and state
ip -br addr                        # addresses
ip route                           # the table
ip route get 198.51.100.10         # the route, next hop and source for one destination
ip neigh                           # neighbour (ARP) table
ping -c3 198.51.100.10             # reply TTL shows how many routers were crossed
# gw
tcpdump -eni eth1 'arp or icmp'    # frames with MAC addresses
sysctl net.ipv4.ip_forward
```

To make a change: `ip addr replace 192.0.2.10/24 dev eth1`, `ip route replace 198.51.100.0/24 via 192.0.2.1`.
Changes made with `ip` do not survive a redeploy.

## What healthy looks like

- Each interface you use is `UP` with the address the design says.
- `ip route get` names the expected next hop and interface.
- The next hop is `REACHABLE`, `STALE` or `DELAY`. `STALE` is normal for an idle entry; `INCOMPLETE` or `FAILED`
  means nobody answered.
- A reply from `beta` arrives with a TTL one lower than it started (Linux starts at 64).

## Further reading

- [RFC 826](https://www.rfc-editor.org/rfc/rfc826) (ARP), [RFC 1812](https://www.rfc-editor.org/rfc/rfc1812) (router
  requirements)
- `man 8 ip-route`, `man 8 ip-neighbour`, `man 8 tcpdump`
