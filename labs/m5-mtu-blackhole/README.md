# M5: MTU blackhole

Level: L3. h1 can ping h2 and fetch a small page from it, but a large download from h2 never finishes.

```sh
mira lab start network/m5
mira lab shell h1
```

## Topology

```text
h1 eth1 10.0.1.1/24 ─ eth1 r1 eth2 10.255.0.0/31 ═ 10.255.0.1/31 eth1 r2 eth2 10.0.2.254/24 ─ eth1 10.0.2.1/24 h2
                                     (the "WAN" link: MTU 1400 on both ends)
```

The 1400 byte WAN link is a limit of the provider and stays as it is. h2 serves HTTP on port 8080:
`/small.txt` (1 KiB), `/big.bin` (2 MiB) and `/big.sha256`. `eth0` on each node is the management interface; leave
it alone.

## Background

Each link has an MTU, the largest packet it carries. TCP sends packets as large as it believes the path allows,
with the "don't fragment" bit set. A router that cannot forward such a packet drops it and returns an ICMP
"fragmentation needed" message with the MTU of the next link. The sender remembers that value for the destination
(`ip route get <address>` shows `mtu`) and sends smaller segments. This is path MTU discovery.

If the ICMP message never arrives, the sender keeps sending packets that are too big. Small ones still get through,
so the connection opens and then stalls.

Useful tools: `ping -M do -s <payload>` (the packet is the payload plus 28 bytes), `tracepath -n <address>`,
`ip route get <address>`, `tcpdump -ni any icmp`, `nft list ruleset` (rule counters), `ss -ti` (`mss`, `pmtu`).

## Task 1: Measure the path MTU

Find the largest packet that reaches h2 from h1, and which router fails to tell the sender about it. Save both in
`/root/results/m5-mtu.txt` on h1:

```text
path_mtu=<bytes>
icmp_dropped_by=<router name>
```

## Task 2: Make big transfers work

Make `curl -o /dev/null --max-time 10 http://10.0.2.1:8080/big.bin` on h1 complete. Fix the network: the WAN MTU
stays 1400, and h1 and h2 keep their MTU, their path MTU settings and their routes.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| Path MTU discovery, ICMP "fragmentation needed", TCP MSS, nftables | The 1400 byte "WAN" is a veth with a lowered MTU; real causes are tunnels, VPNs and PPPoE |
| The blackhole is a firewall rule on a router | h1's route to the lab sets `advmss 1460`, so what h1 learns from its own pings does not shrink its downloads |
