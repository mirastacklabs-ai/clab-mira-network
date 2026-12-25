# M6: Conntrack and nftables

Level: L3. A client cannot load a web page through a stateful firewall, and the firewall's connection table fills up.

```sh
mira lab start network/m6
docker exec -it clab-mira-network-m6-conntrack-firewall-fw bash
```

The last command opens a shell on `fw`; change the node name for the others. On macOS, add
`--context colima-mira-lab` after `docker` (see [Getting started](https://github.com/mirastacklabs-ai/clab-mira-network/blob/main/docs/guide/getting-started.md#5-open-a-shell-on-a-node)).

Allow about a minute after start: the lab is ready once the table is nearly full.

## Topology

```text
cl eth1 10.0.1.1/24 ── eth1 10.0.1.254/24  fw  eth2 10.0.2.254/24 ── eth1 10.0.2.1/24 sv
```

sv serves a web page on port 8080, receives UDP "telemetry" on 5140 and has an admin service on port 2222 that must
stay unreachable from cl. cl sends 20 telemetry datagrams a second, each from a new source port. fw's rules are in
`/etc/nftables.conf`. `eth0` on each node is the management interface; leave it alone.

## Background

A stateful firewall remembers every flow in the **conntrack** table. A rule can then match on the state of the flow a
packet belongs to: `new` for the first packet, `established` once both directions have been seen, `related` for
traffic the flow caused. With a `drop` policy, a reply gets through only if a rule accepts it.

```sh
nft -a list chain inet filter forward   # rules with handles and counters
nft list counters                       # which rule is being hit
conntrack -L                            # entries, with the seconds each has left
conntrack -C                            # how many
sysctl -a 2>/dev/null | grep nf_conntrack   # timeouts
```

Each entry lives until its timeout runs out. The timeout is set when a packet refreshes the entry, so changing a
sysctl leaves existing entries on their old deadline; `conntrack -D` removes them.

This firewall has a budget of 1024 connections. When it is used up, new connections are dropped.

## Task 1: Let the replies back

cl cannot load `http://10.0.2.1:8080/`. Fix fw's forward chain. Keep the drop policy, the budget rule and the block
on port 2222. While the budget is used up, a correct rule still drops new connections; Task 2 deals with that, and
deleting the telemetry entries (`conntrack -D -p udp`) makes room for a while.

## Task 2: Stop the table filling

Find why the table holds so many entries and keep it at half the budget or less, while telemetry still flows. Save
the UDP timeout as it was in `/root/results/m6-ct.txt` on fw:

```text
udp_timeout_was=<seconds>
```

After a change, the table takes one timeout to reach its new size. Check your work with `mira lab check`;
`mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| nftables rules, conntrack entries, states, timeouts, `conntrack -C` and the flush, all inside fw's own network namespace | The table limit: `nf_conntrack_max` is global to the VM and read-only in a container, so the lab never fills the real table |
| New connections are dropped when too many are open | The limit is an nftables `ct count` rule with a budget of 1024 on fw |
| `tcpdump` sees every packet | The "wire" is a veth pair |
