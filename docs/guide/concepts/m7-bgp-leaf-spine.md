# M7: BGP in a leaf-spine fabric

## The idea

In a **leaf-spine** fabric every leaf switch links to every spine, so two leaves have one path per spine. Data
centres often run **eBGP** between them: each leaf has its own AS number and the spines share one, on point-to-point
`/31` links.

A BGP session runs over TCP port 179. It moves through `Idle`, `Connect` or `Active` (no TCP connection yet),
`OpenSent`, `OpenConfirm` and `Established`. Each end checks the other's OPEN message, including the AS number; a
mismatch is answered with a NOTIFICATION naming the reason. Sessions can be authenticated with a shared password,
using the TCP MD5 signature option.

BGP picks best paths, zebra installs them in the kernel. With **ECMP** (equal-cost multipath) the kernel holds several
next hops and picks one per flow. BGP limits how many with `maximum-paths`.

## Tools

On an FRR router, `vtysh` is the shell:

```sh
vtysh -c 'show bgp summary'              # state, or number of prefixes received
vtysh -c 'show bgp neighbors 203.0.113.1' # details and last reset reason
vtysh -c 'show ip bgp 198.51.100.0/24'   # every path BGP knows
vtysh -c 'show ip route 198.51.100.0/24' # what zebra selected
ip route show 198.51.100.0/24            # what the kernel holds
tcpdump -ni eth1 -v tcp port 179         # the session on the wire
traceroute -n -p 33500 198.51.100.10     # vary the port: ECMP chooses per flow
```

A minimal configuration, between documentation AS numbers:

```text
router bgp 64500
 neighbor 203.0.113.1 remote-as 64501
 address-family ipv4 unicast
  network 192.0.2.0/24
  maximum-paths 2
 exit-address-family
```

Change it with `conf t` inside `vtysh`, and save with `write memory`.

## What healthy looks like

- Every neighbour shows a prefix count, not a state name, in `show bgp summary`.
- The route is marked `proto bgp` in `ip route`, with one `nexthop` per spine.
- A link or spine that fails removes only its own next hop.

## Further reading

- [RFC 4271](https://www.rfc-editor.org/rfc/rfc4271) (BGP-4), [RFC 2385](https://www.rfc-editor.org/rfc/rfc2385)
  (TCP MD5), [RFC 7938](https://www.rfc-editor.org/rfc/rfc7938) (BGP in data centres)
- [FRR BGP documentation](https://docs.frrouting.org/en/latest/bgp.html)
