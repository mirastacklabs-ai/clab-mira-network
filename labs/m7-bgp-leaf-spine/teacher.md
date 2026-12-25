# M7 teacher notes

## Learning goals

- Build an eBGP leaf-spine picture: one AS per leaf, one shared by the spines, /31 links.
- Read `show bgp summary` and `show bgp neighbors` to tell a policy or parameter error (a NOTIFICATION) from a
  transport error (no TCP connection).
- Say why a TCP-MD5 mismatch produces no BGP error.
- Separate the three places a route lives: the BGP table, zebra's selection and the kernel FIB.
- Say what ECMP needs: equal paths in BGP and `maximum-paths` above 1.

## Concepts by task

- t1: eBGP, AS numbers, the OPEN message, NOTIFICATION codes, BGP states.
- t2: BGP runs over TCP port 179; RFC 2385 signs each segment; unsigned or wrongly signed segments are dropped by
  the kernel, so the failure looks like a silent peer.
- t3: best path, multipath, `maximum-paths`, FIB next hops, per-flow hashing, TTL across three routers.

## Checks

Values are what each check prints in the broken lab and after the fix, measured on arm64: 6 broken and 8 fixed runs in
one deployment each, plus two `lab verify` replays. Every run gave the same value. The checks compare states, not
timings.

### t1-leaf1

Counts leaf1's two spine peers (`10.255.1.1`, `10.255.2.1`) that are `Established`, with peer AS 65000 and at least
one prefix received, from `show bgp summary json`. Broken: `leaf1_up=1`. Fixed: `leaf1_up=2`.

### t2-leaf2

The same on leaf2 for `10.255.3.1` and `10.255.4.1`. Broken: `leaf2_up=1`. Fixed: `leaf2_up=2`.

On a router, `nstat -az TcpExtTCPMD5Failure` counts the segments dropped for a wrong signature. It rises on both leaf2
and spine1 while the keys differ.

### t2-auth

Both leaf2 neighbours still have a password, set on the neighbour or its peer group, in the running config. This is a
guard: it already holds in the broken lab (`auth_kept=1`) and fails if the learner removes authentication.

### t3-ecmp

Next hops of `10.0.2.0/24` that zebra selected from BGP and that the kernel holds with `proto bgp`, one per spine.
Static routes, also with `proto bgp` added by hand, do not count. Broken: `paths=0`. With tasks 1 and 2 done but
`maximum-paths 1`: `paths=1`. Fixed: `paths=2`.

### t3-ping

Counts replies from `10.0.2.1` with TTL 61 (three routers), so an address for h2 put on a nearer node does not count.
Broken: `received=0`. Fixed: `received=5`. It already passes once the leaf1 session is up, because one path is enough.

### t3-loop

Needs `spine_as=65000` and `paths=2` in `/root/results/m7-fabric.txt` on h1, a reply from leaf2's loopback
`10.254.0.12`, and traceroutes with different ports that answer from both spines at the second hop. Broken:
`fabric_ok=0`, also with a hand-written file. With one path only: `fabric_ok=0`. Fixed: `fabric_ok=1`. It takes about
1 s.

## Sim pitfalls

- A session takes up to some seconds to come back after a change; `connect` retries every 5 s.
- The spine-leaf link that is healthy (spine2 to leaf2) is a reference to compare with.
- h1 and h2 route `10.0.0.0/16` and `10.254.0.0/16` to their leaf.
- ECMP chooses per flow, so one `ping` or `traceroute` shows only one spine.
- The spines answer traceroute without ICMP rate limiting (`icmp_ratelimit=0` in their own namespace).
- `write memory` writes `/etc/frr/frr.conf` in the node; `mira lab reset` redeploys the lab and drops it.

## If stuck

- Ask which of the four sessions are up, and draw them on the topology.
- For the silent one, ask what must succeed before BGP can send anything.
- For ECMP, ask what BGP knows and what the kernel holds, and what limits the step between them.
