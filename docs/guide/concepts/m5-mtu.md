# M5: MTU and path MTU discovery

## The idea

The **MTU** of a link is the largest IP packet it carries. The **path MTU** is the smallest MTU on the way. TCP
announces a maximum segment size (**MSS**, usually MTU minus 40 for IPv4) in the handshake and sends with the "don't
fragment" bit set. A router that cannot forward such a packet drops it and returns ICMP "fragmentation needed"
(type 3, code 4) with the next link's MTU. The sender remembers it per destination. This is path MTU discovery.

If that ICMP message is lost or filtered, large packets vanish while small ones work: a *blackhole*. Firewalls should
let this ICMP type through. Some routers also rewrite the MSS in the handshake ("MSS clamping").

## Tools

```sh
# alpha
ping -M do -s 1472 198.51.100.10     # 1472 + 28 header bytes = a 1500 byte packet
tracepath -n 198.51.100.10           # reports the path MTU it learns
ip route get 198.51.100.10           # a learned value appears as "mtu"
ss -ti                               # mss and pmtu per connection
ip -br link                          # local MTUs
# gw
tcpdump -ni any icmp
nft list ruleset                     # rules and their counters
```

MSS clamping is done with a firewall rule on the router; `man 8 nft` covers TCP option rules.

## What healthy looks like

- A `ping -M do` of the expected size gets a reply; one byte more gets an immediate "message too long".
- A large download and a small one both complete.
- When the path is narrower than the local link, the sender learns it, and `ip route get` shows that `mtu`.

A host that has already learned a path MTU refuses large pings locally; this is expected.

## Further reading

- [RFC 1191](https://www.rfc-editor.org/rfc/rfc1191) (path MTU discovery),
  [RFC 2923](https://www.rfc-editor.org/rfc/rfc2923) (problems with it),
  [RFC 4821](https://www.rfc-editor.org/rfc/rfc4821) (packetization layer discovery)
- `man 8 ping`, `man 8 tracepath`
