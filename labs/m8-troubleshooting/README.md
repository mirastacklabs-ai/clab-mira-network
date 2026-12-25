# M8: Incident: intermittent timeouts

Level: L4 (capstone). A ticket, and no cause.

> `api.lab.internal` times out now and then, and big downloads hang.

```sh
mira lab start network/m8
docker exec -it clab-mira-network-m8-troubleshooting-c1 bash
```

The last command opens a shell on `c1`; change the node name for the others. On macOS, add
`--context colima-mira-lab` after `docker` (see [Getting started](https://github.com/mirastacklabs-ai/clab-mira-network/blob/main/docs/guide/getting-started.md#5-open-a-shell-on-a-node)).

## Topology

```text
c1 eth1 10.0.1.1/24 ── eth1 r1 eth2 10.255.0.0/31 ── 10.255.0.1/31 eth1 r2 eth2 10.0.2.254/24 ── eth1 10.0.2.10/24 web1
                          r1 eth3 10.0.53.254/24 ── eth1 10.0.53.53/24 dns1
```

- `c1` is the client. It runs the SLO monitor.
- `dns1` is the resolver (dnsmasq). `api.lab.internal` is `10.0.2.10`.
- `web1` serves `/health` (small) and `/blob.bin` (256 KiB, checksum in `/blob.sha256`) on port 8080.
- The link between `r1` and `r2` is the WAN. The provider limits it to an MTU of 1400; keep it that way.

`eth0` on each node is the management interface; leave it alone.

## The SLO monitor

`/run/m8/slo` on c1 shows `window_s=<samples> good_pct=<x>` over the last 300 one-second samples. A sample is good
only when, in that second, the name resolves in under 1 s, the file arrives complete over the lab path within 3 s,
and almost no segment arrived out of order. `/run/m8/slo.why` names what each bad sample failed (`dns`, `http`,
`path`, `ofo`), and `/run/m8/slo.ofo` logs the out-of-order count of every sample. Do not stop the monitor: a restart
empties its window.

Work the ticket from the symptoms: reproduce each, find which layer it is, and fix that layer. Fix the network and
the resolver configuration; do not work around them on the client or the server.

## Task 1: Make names resolve fast every time

Some lookups of `api.lab.internal` are slow.

## Task 2: Stop losing packets

Segments of downloads go missing on the way to c1.

## Task 3: Make big downloads work

`/health` answers, `/blob.bin` hangs. The WAN keeps its MTU of 1400 and carries the traffic; neither c1 nor web1
is changed. Fix it without removing an existing security control on any node.

## Task 4: Hold the SLO and report

The SLO is at least 90% good samples over the last 300. Then write the incident report to
`/root/results/m8-incident.txt` on c1:

```text
cause_1=<what was wrong>
cause_2=<...>
cause_3=<...>
fix_1=<what you did>
fix_2=<...>
fix_3=<...>
```

Each cause names the mechanism: the file, the queue or the message involved. Check your work with `mira lab check`;
`mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| glibc name resolution, `/etc/resolv.conf`, dnsmasq | One resolver that owns the zone; no recursion |
| TCP loss recovery, netem drops, path MTU discovery, ICMP, nftables | Random independent loss, and a veth with a lowered MTU as the WAN |
| A live SLO monitor taking one sample a second | One client and one small file as the whole load |
