# M8 teacher notes

<!-- session-rules:begin (generated from teacher/session-rules.md by make sync-rules) -->

## Session rules (tutor)

- Coach; do not give the answer. Never quote `teacher/answers/` or `solution.md`.
- Never write the command or config change that fixes the fault. Ask the learner what they think the fix is,
  and let them type it.
- Run `mira lab check` only when the learner asks for it.
- Use the check's hints first, in order (`mira lab hint --check <check-id>`); no solution step before both.
- Ask before applying a fix, and before `mira lab solution`, with or without `--apply`: name what it will change
  and wait for a yes.
- Never write the learner's `/root/results` files.
- In M8 name no cause, not even as a list of suspects, and do not offer to name one later.
- `show` has no network commands (no `ip`, `ss`, `tc`, `nft`, `dig`, `ping`, `tcpdump`). Give the learner one command
  and the node to run it on, ask for the pasted output, and never guess it.
- Node shell: `docker exec -it clab-mira-network-<lab id>-<node> bash` (macOS: add `--context colima-mira-lab` after
  `docker`).

<!-- session-rules:end -->

## Learning goals

- Work a ticket from symptoms to causes, without being told where to start.
- Separate three independent faults by layer: name resolution, packet loss, path MTU.
- Fix each without taking away a safeguard or working around it on a host.
- Hold a service level objective, say why it lags behind the fix, and write a short incident report.

## Concepts by task

- t1: `nsswitch.conf`, `resolv.conf`, resolver order, `options rotate` and `timeout`, `dig` against `getent` (M2).
- t2: TCP loss recovery, out-of-order data at the receiver, per-hop queue counters (M4).
- t3: MTU, path MTU discovery, ICMP "fragmentation needed", MSS clamping (M5).
- t4: an SLO over a window of samples, its monitor, the incident report.

## Checks

Values are what each check prints in the broken lab and after the fix, measured on arm64 (colima-mira) unless marked
CI. The CI probe (run 51843342286, amd64 and arm64, 5 deploys each) ran lab commit 57a2d71, before the review fixes:
later commits changed guards and the t2 limit.

### t1-dns

Ten `getent ahostsv4` lookups in a row, each cut off at 1 s. Also needs: every `nameserver` is `10.0.53.53` and it is
reached through r1, `hosts:` has `dns`, `/etc/hosts` has no `api.lab.internal` line, and `dig` answers `10.0.2.10`.
`NA` when the lookups are fast but one of these is false. Broken: `slow_lookups` 3 to 5. Fixed: 0 (the same in CI on both architectures). A lookup is slow
when rotation starts it at the dead server: it then takes 1 or 2 s.

### t2-loss

Three downloads of `blob.bin` with a small MSS, so the MTU fault does not stall them, and the growth of
`TcpExtTCPOFOQueue` on c1. `NA` when a transfer is incomplete or did not arrive on eth1 through r1. The counter is
c1's, so the monitor's transfers during the check are part of the measurement. Threshold: under
20. Broken (loss on): 123 and 154 to 207 over 6 runs. Fixed: 0 to 6 over 6 runs. CI, with the earlier socket buffer:
broken 104 to 177, fixed 0, over 5 runs of each per architecture. Loss made another way (an `nft` drop on a router) still
fails: measured 121, with the earlier buffer, with a drop on r1's forward chain.

### t3-big

Downloads `blob.bin` by address with a 10 s limit: 262144 bytes, the served sha256, received on eth1, and c1's ping
to web1 crosses two routers (TTL 62). Broken: `big_ok=0`. Fixed: `big_ok=1`, with either the ICMP fix or MSS clamping
on a router.

### t3-wan

r2's eth1 keeps MTU 1400 and forwards c1-bound traffic, r2 has only the three default `ip rule` entries, and no route with an
`mtu`.
`wan_mtu=1400`; `1500` after raising it; `NA` for a detour or a route MTU.

No nft `fwd` or `dup` statement and no `tc filter` on a lab link either.

### t3-wan-r1

The same on r1's eth2 toward web1.

### t3-edge

From c1, a UDP packet to a closed port of r2 and one to an unused address behind r2 must get no ICMP error back.
Deleting or flushing r2's table lets them out: `edge_ok=0`. With `icmp code frag-needed accept` or MSS clamping it
stays `edge_ok=1`.

### t3-hosts

web1 keeps MTU 1500, `tcp_mtu_probing` and `ip_no_pmtu_disc` 0, no route with `mtu`, `window` or `advmss`, the route
to c1 through r2, only the default `ip rule` entries, and the nftables rules as at the start and no legacy iptables table. `hosts_ok=1`; `0` with a workaround.

### t3-c1

The same on c1, whose route keeps `advmss 1460` as set at start, and whose `tcp_rmem`, `tcp_window_scaling` and
`tcp_moderate_rcvbuf` keep their start values. A small window hides loss: with
`tcp_rmem` at 4096 and the loss still on, 26 of 55 monitor samples passed (none at the start value).

### t4-slo

Share of good samples among the last 300, one a second; at least 90. `NA` unless the monitor runs, its heartbeat is
under 5 s old, it is at least 300 s old, its 300-line ring gives the same share, and a sample taken by the check is
good too (one retry). A sample is good when the name
resolves in under 1 s, the file arrives over eth1 through r1 within 3 s, and at most 8 segments arrived out of order.
The monitor keeps the ring in memory and rewrites the file every second, so editing the file does not help.

Per-sample out-of-order counts (`/run/m8/slo.ofo`): broken (name and MTU fixed, loss on), 64 of 65 samples 17 to 93 and one 0; fixed, 296 of 300
samples 0, three 1 and one 5. CI, fixed, 1500 samples per architecture: at most 4 (amd64) and 3 (arm64). The broken
margin of the per-sample limit of 8 comes from the arm64 loss-only figures above (17 to 93); CI did not measure that
state.

Good share: broken `0.0` to `1.3` (all samples bad while the MTU is blocked; loss alone leaves about 1 good sample in
65); fixed, `100.0` over a full window (CI: 100.0 in 5 windows per
architecture). CI could not measure a full broken window: a broken sample takes about 4.4 s, so after 310 s the window
is partial and the check prints `NA`, which fails as intended.

Margin (plan section 5), as bad samples of 300 with a limit of 30: fixed, 0; broken with only the name fault left,
about half (an estimate from the lookup timings, not a measurement; every other lookup slow); broken with only loss
left, about 295.

### t4-report

`/root/results/m8-incident.txt` on c1 has `cause_1`..`cause_3` that mention `resolv` or `nameserver`, `loss` or
`netem`, and `mtu` or `icmp`, each in a different line, and non-empty `fix_1`..`fix_3`; the monitor runs; at least 45 of its last 60 samples
are good. A complete file in the broken lab gives `report_ok=0`.

## Sim pitfalls

- The monitor's limit of 8 is per 256 KiB transfer; print one measurement with `tail -n 1 /run/m8/slo.ofo` on c1.
- After the last fix, `t4-slo` needs about 5 minutes for bad samples to age out. `mira lab solution --apply` waits.
- `getent hosts` asks for IPv6 and IPv4 one after the other, so with rotation every call takes 1 s or more. Use
  `getent ahostsv4` or `curl -w '%{time_namelookup}'` to see that only some lookups are slow.
- c1's lab route has `advmss 1460`, so the MTU that c1 learns from r1 does not change what it asks web1 to send.
- web1 learns the path MTU after the ICMP fix and keeps it for 10 minutes; `ip route flush cache` on web1 forgets it.
- A monitor started again by hand starts an empty window, which costs 5 minutes.
- Offloads are off on the lab links, so one drop is one segment.
- The learners are root in privileged nodes. The checks stop the usual shortcuts, not deliberate impersonation: a
  copy of web1 on another node, a proxy posing as it, `LD_PRELOAD`, `tc pedit`, or replaced tools.
- `mira lab reset` restores all three faults.

## If stuck

- If the monitor is not running, start it on c1 (its window starts empty):
  `setsid -f sh /opt/lab/m8-slo.sh </dev/null >>/var/log/m8-slo.log 2>&1`.
- Ask which of the three symptoms the learner can reproduce, and start there.
- For each, ask which layer it is: a name, a lost packet, or a packet too large.
- `tail /run/m8/slo.why` names what is still failing: `dns`, `http`, `path` or `ofo`.
- Point back to the M2, M4 or M5 task with the same symptom.
