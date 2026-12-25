# M7: BGP leaf-spine

Level: L3. Two leaves, two spines, one host behind each leaf. The fabric should carry traffic over both spines; it
does not.

```sh
mira lab start network/m7
docker exec -it clab-mira-network-m7-bgp-leaf-spine-leaf1 bash
```

The last command opens a shell on `leaf1`; change the node name for the others. On macOS, add
`--context colima-mira-lab` after `docker` (see [Getting started](https://github.com/mirastacklabs-ai/clab-mira-network/blob/main/docs/guide/getting-started.md#5-open-a-shell-on-a-node)).

## Topology

```text
            spine1 (AS 65000, lo 10.254.0.1)      spine2 (AS 65000, lo 10.254.0.2)
              eth1 │      eth2 ╲               ╱ eth1      │ eth2
leaf1 (AS 65001)  eth3 ────────────╳──────────── eth4        leaf2 (AS 65002)
 lo 10.254.0.11, eth1 10.0.1.254/24 ── h1 10.0.1.1     lo 10.254.0.12, eth1 10.0.2.254/24 ── h2 10.0.2.1
```

| Link (/31, leaf is `.0`, spine is `.1`) | Network |
|---|---|
| leaf1 eth3 — spine1 eth1 | `10.255.1.0/31` |
| leaf1 eth4 — spine2 eth1 | `10.255.2.0/31` |
| leaf2 eth3 — spine1 eth2 | `10.255.3.0/31` |
| leaf2 eth4 — spine2 eth2 | `10.255.4.0/31` |

Every router runs FRR; `vtysh` is its shell. Each leaf has its own AS and the spines share one. All sessions are
authenticated and must stay so. The session between spine2 and leaf2 works: use it to see what "good" looks like. `eth0` on each node
is the management interface; leave it alone.

## Background

A BGP session is a TCP connection to port 179. It moves through `Idle`, `Active` or `Connect` (no TCP yet),
`OpenSent`, `OpenConfirm` and `Established`. Each end checks the other's OPEN message, including its AS number; a
mismatch is answered with a NOTIFICATION that names the reason.

Commands that help:

- `show bgp summary`: one line per neighbour, with its state or the number of prefixes received.
- `show bgp neighbors <ip>`: state, timers, last reset reason and notification.
- `show ip bgp <prefix>`: every path BGP knows for a prefix.
- `show ip route <prefix>` and `ip route show <prefix>`: what zebra selected and what the kernel holds.

When two equal paths are installed, the kernel picks one per flow (ECMP, equal-cost multipath).

Change the configuration with `conf t` in `vtysh` and save it with `write memory`.

## Task 1: Fix the session with the wrong AS

One session on leaf1 does not come up, and BGP says why. Fix it.

## Task 2: Fix the session that never starts

One session on leaf2 does not come up, and BGP logs no error. Find the layer that fails and fix it. The
sessions are authenticated and must stay so.

## Task 3: Use both spines

leaf1 should send traffic for h2's subnet over both spines. Make the kernel hold two next hops. Then, from h1, ping
h2 (`10.0.2.1`) and save what you found in `/root/results/m7-fabric.txt` on h1:

```text
spine_as=<the AS of the spines>
spines_seen=<spine address>,<spine address>
```

`spines_seen` lists the addresses that answer at the second hop of `traceroute -n -p <port> 10.254.0.12` from h1,
over several ports.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| FRR `bgpd` and `zebra`, eBGP, session authentication, ECMP in the kernel FIB | Switches are Linux routers: no ASIC |
| `tcpdump` sees every BGP segment | No BFD, and link speeds are whatever the VM gives |
| BGP's timers and state machine | Timers are the short `datacenter` profile ones |
| Kernel ECMP hashing | Hashing is the kernel's, here over addresses and ports (`fib_multipath_hash_policy=1`) |

The routers run with `no bgp ebgp-requires-policy`, so that the lab is about the three faults and not about route
policy. A real fabric filters what it accepts and announces.
