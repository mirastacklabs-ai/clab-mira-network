# M4: Loss and retransmits

Level: L2. Transfers from h1 to h2 are slow and resend data. Find which hop loses packets and stop it.

```sh
mira lab start network/m4
docker exec -it clab-mira-network-m4-loss-retransmits-h1 bash
```

The last command opens a shell on `h1`; change the node name for the others. On macOS, add
`--context colima-mira-lab` after `docker` (see [Getting started](https://github.com/mirastacklabs-ai/clab-mira-network/blob/main/docs/guide/getting-started.md#5-open-a-shell-on-a-node)).

## Topology

```text
h1 eth1 10.0.1.1/24 ── eth1 10.0.1.254/24  r1  eth2 10.255.0.0/31
                                                  │  (the WAN link)
h2 eth1 10.0.2.1/24 ── eth2 10.0.2.254/24  r2  eth1 10.255.0.1/31
```

h1 sends, r1 and r2 route, h2 receives. h2 runs `iperf3` servers on port 5201 (yours) and 5202 (used by the
checks, leave it alone). Each server takes one test at a time. `eth0` on each node is the management interface;
leave it alone. Segmentation offloads are off on the lab links, so each frame carries one TCP segment.

## Background

TCP numbers what it sends and the receiver acknowledges it. A gap in the acknowledgements, or silence, makes the
sender send the data again. The result is a transfer that still completes, only slower, so loss is easy to miss.

Where to look, from coarse to fine:

1. One connection: `ss -ti` while a transfer runs shows `retrans`, `lost` and `cwnd` (the congestion window, which
   loss keeps small).
2. One host: `nstat -az TcpRetransSegs` is the count of segments resent since the node started (`-a` for totals).
3. One hop: every interface has a queue that counts what it drops (`tc -s qdisc show`), and `ip -s link` counts
   what the interface itself did.

Both ends of a path see the same retransmits wherever the loss is. Only the per-hop counters say where.

## Task 1: Find the lossy hop

Send data from h1 (`iperf3 -c 10.0.2.1`), see that TCP resends, then find the router and interface that drop the
packets. Save `/root/results/m4-hop.txt` on h1:

```text
hop=<r1 or r2>
dev=<interface name>
retrans=<a retransmit count you read on h1>
```

## Task 2: Remove the loss

Stop the packets being dropped. Change only what drops them: the rest of the path, including the delay on the link
between the routers, must stay as it is.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| TCP loss recovery (SACK, RACK, timeouts), netem drops, the kernel's counters | Loss is random and independent; real loss often comes in bursts (congestion, bad optics) |
| Routing through two kernels, per-interface queue statistics | Link speed is whatever the VM gives; offloads are off |
