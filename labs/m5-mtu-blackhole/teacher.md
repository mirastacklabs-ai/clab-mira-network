# M5 teacher notes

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

- Recognise a path MTU blackhole: small requests work, large transfers stall.
- Measure a path MTU with `ping -M do` or `tracepath`, and say why the payload is 28 bytes less than the packet.
- Explain path MTU discovery and what breaks when ICMP "fragmentation needed" is filtered.
- Choose between the two fixes: deliver the ICMP message, or clamp the MSS on a router.

## Concepts by task

- t1: MTU, the "don't fragment" bit, ICMP type 3 code 4, `tracepath`, the route cache.
- t2: TCP MSS and the handshake, segment retransmission, nftables chains and counters, MSS clamping.

## Checks

Values are what each check prints in the broken lab and after the fix, measured on arm64. amd64 is covered by CI.

### t1-pmtu

Needs `path_mtu=1400` in `/root/results/m5-mtu.txt` on h1 and a live `ping -M do -s 1372` reply from h2. Broken: `pmtu_ok=0`. Fixed: `pmtu_ok=1`.

### t1-where

Needs `icmp_dropped_by=r2` in the same file and a live ping reply from h2. Broken: `where_ok=0`. Fixed: `where_ok=1`.

### t2-big

Downloads `big.bin` with a 10 s limit. Needs 2097152 bytes, the served sha256, and at least that many bytes received
on h1's `eth1`, so a route through the management network does not count. h2 must also answer three pings
with TTL 62 (two routers). Broken: `big_ok=0` in 5 of 5 runs (timeout after 10 s with 0 bytes). Fixed: `big_ok=1` in 5 of 5 runs, the check taking
437 to 448 ms.

### t2-wan

On r2: only the three default policy rules, `eth1` MTU 1400, the route for traffic from h2 to h1 via `10.255.0.0` out of `eth1`, and no route with an
`mtu`. Broken and fixed: `wan_mtu=1400`; `NA` when one of these is changed.

### t2-path

On r1: only the three default policy rules, `eth2` MTU 1400, the route for traffic from h1 to h2 via `10.255.0.1` out of `eth2`, no route with an `mtu`
and nothing listening on port 8080. Broken and fixed: `path_ok=1`; `0` when one of these is changed.

### t2-hosts

On h2: only the three default policy rules, MTU 1500, `tcp_mtu_probing` 0, `ip_no_pmtu_disc` 0, no route with an `mtu`, `window` or `advmss`, the route to h1 through
r2, no nftables rule rewriting the MSS or the DF bit, and port 8080 served by `busybox httpd`. The learned path MTU of the route cache is allowed: after
the ICMP fix h2 shows `mtu 1400` in `ip route get 10.0.1.1`, an exception that expires, not a configured lock. Broken and fixed without workarounds: `hosts_ok=1`; `0` with a workaround.

### t2-h1

The same on h1, whose route to the lab must keep `advmss 1460` as set at start. Broken and fixed without workarounds: `h1_ok=1`; `0` with a workaround.

## Sim pitfalls

- h1's route carries `advmss 1460`. Without it, the path MTU that h1 learns from r1 while bisecting would lower the
  MSS it advertises, and the download would work for ten minutes with nothing fixed.
- h1 learns the path MTU from r1, so after one failed probe `ping` reports "message too long" locally.
- h2's learned path MTU expires after ten minutes. `mira lab reset` also clears it.
- Clearing the DF bit on a router (the routers then fragment) also passes. Accept it as a network-side fix and
  discuss why fragmenting is the weaker choice.
- The fault is a `drop` rule for ICMP destination-unreachable in r2's `output` chain, on top of the lowered WAN MTU.
- If the ICMP fix is reverted, the download keeps working until h2's cached path MTU expires. `ip route flush cache`
  on h2 shows the truth.
- The checks defeat shortcuts such as host settings, route metrics, other paths and forged files. They do not try to
  defeat deliberate impersonation by root: another node's address on a node, a proxy posing as h2, `LD_PRELOAD`,
  `tc pedit` rewrites, bind mounts over `/opt/lab` or replaced tools.

## If stuck

- Ask which sizes work, and in which direction the large packets travel.
- Ask who should tell h2 that its packet is too big, and how the learner would see that message.
- Have the learner compare the `nft list ruleset` counters on r2 before and after a download.
