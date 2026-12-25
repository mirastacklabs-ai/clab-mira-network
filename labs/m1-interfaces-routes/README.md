# M1: Interfaces, routes, ARP

Level: L1. Two hosts sit behind one router and cannot reach each other.

```sh
mira lab start network/m1
docker exec -it clab-mira-network-m1-interfaces-routes-h1 bash
```

The last command opens a shell on `h1`; change the node name for the others. On macOS, add
`--context colima-mira-lab` after `docker` (see [Getting started](https://github.com/mirastacklabs-ai/clab-mira-network/blob/main/docs/guide/getting-started.md#5-open-a-shell-on-a-node)).

## Topology

```text
h1 eth1 10.0.1.1/24 ── eth1 10.0.1.254/24  r1  eth2 10.0.2.254/24 ── eth1 10.0.2.1/24 h2
```

This is the plan of the network as designed. The running lab does not fully match it. `eth0` on each node is the
management interface; leave it alone.

## Background

To send a packet a host asks three questions:

1. Which route matches the destination? `ip route get <address>` shows the answer: the next hop, the outgoing
   interface and the source address. An address on an interface creates a "connected" route for its subnet.
2. What is the next hop's MAC address? ARP asks the link, and the answer is kept in the neighbour table
   (`ip neigh`). `REACHABLE`, `STALE` and `DELAY` mean a MAC is known; `INCOMPLETE` and `FAILED` mean nobody
   answered.
3. What goes on the wire? `tcpdump -eni eth1` shows the frames, with MAC addresses.

A router does the same for each packet it forwards, and lowers the TTL by one.

## Task 1: Fix h1's next hop

Find why h1 cannot get its packets to the router, and fix it. Then save the router's MAC address as h1 sees it in
`/root/results/m1-path.txt` on h1:

```text
gw_mac=<aa:bb:cc:dd:ee:ff>
```

## Task 2: Give r1 its missing address

r1 should be the gateway of both subnets. Look at its interfaces and fix what is missing.

## Task 3: Prove the path

Ping h2 (`10.0.2.1`) from h1. Add the TTL of a reply to `/root/results/m1-path.txt` on h1:

```text
ttl=<n>
```

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| Kernel routing, ARP and the neighbour states, TTL, veth devices | The "wire" is a veth pair |
| `tcpdump` sees every frame | Link speed is whatever the VM gives |
