# M4 teacher notes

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

- Read retransmits per connection (`ss -ti`) and per host (`nstat -az TcpRetransSegs`).
- Explain why both ends of a path see the same symptom wherever the loss is.
- Localise loss with per-hop queue counters (`tc -s qdisc`), before and after a transfer.
- Change only the faulty setting on a shared path, and tell delay from loss.

## Concepts by task

- t1: sequence numbers and acknowledgements, fast retransmit and timeouts, `cwnd`, host counters against hop
  counters.
- t2: netem as a queue discipline on one interface's egress; delay and loss are separate settings; verifying a fix
  with a fresh measurement.

## Checks

Values are what each check prints in the broken lab and after the fix. The `t2-clean` ranges are from the CI probe
(run 51843342286) on amd64 and arm64; the other values were measured on arm64 (colima-mira).

### t1-hop

Needs `hop=r2` and `dev=eth2` in `/root/results/m4-hop.txt` (any case), and at least 20 segments resent by h1 that
did not come from the checks' own transfers (`t2-clean` records its share in `/run/m4/check-retrans`). A file
written without sending anything fails. Broken: `hop_ok=0`. Fixed: `hop_ok=1`.

### t1-retrans

Needs `retrans=` to be at least 20 and at most h1's live `TcpRetransSegs`, and the same 20 segments of the learner's
own as `t1-hop`. The count may include what the checks resent, so a learner who reads the total after a `lab check`
still passes. Broken: `retrans_ok=0`. Fixed: `retrans_ok=1`.

### t2-clean

Moves at least 4 MiB between h1 and h2 on port 5202 in each direction (`iperf3` and `iperf3 -R`), capped at 100
Mbit/s, and divides the sender's retransmitted segments by the segments that arrived (bytes received / 1448). Each
direction runs twice and the lower value counts; the check prints the worse direction. Under loss iperf3 ends the
test with data still queued, so bytes sent would understate the rate. With `-b`, iperf3 can overshoot the size, up
to about 12 MiB in one second. A run counts only if h1 has no added `ip rule` and routes to h2 through r1 on `eth1`,
the segment size is 1448, and (toward h2) the round trip is 2 ms or more, so it crossed the WAN delay. Threshold
1.0.

CI probe: 5 broken and 5 fixed independent deploys per architecture, at lab commit 346bbbe (later commits changed only
check bookkeeping and guards, not the measured quantity).

| `retrans_pct` | amd64 | arm64 |
|---|---|---|
| Broken | 3.98 to 5.16 | 4.62 to 5.46 |
| Fixed | 0.00 | 0.00 |

Measured directly, the broken lab gave 4.83 to 5.78 toward h2 and 0.00 to 0.01 toward h1. The threshold meets plan §5
on both: the worst fixed value is 0 and the best broken value (3.98) is over twice 1.0. Earlier runs on arm64 (colima):
broken 4.17 to 5.63 toward h2, fixed 0.00 to 0.02; loss of 5% moved to the return direction measured 5.52, and on h2
4.39. `NA` means a transfer did
not run as above (port busy, a path that passes no data, a changed route or MTU).

### t2-wan

Runs on r1. Needs netem at the root of `eth2` with a delay of 1 ms or more and no loss setting above zero, h1's
packets for h2 still routed to r2 over `eth2`, and only the three default `ip rule` entries. Broken: `wan_ok=1` (the
delay is there from the start, and must stay). Fixed: `wan_ok=1`.

### t2-path

Runs on r2. Needs no netem loss, corruption or duplication on any interface, no `tc` filter that drops, no `drop` or
`reject` anywhere in the `nft` ruleset, `ip_forward=1`, forwarded packets, only the three default `ip rule` entries,
and both directions routed between r2's lab interfaces (not over `eth0`). Broken: `path_ok=0`. Fixed: `path_ok=1`.
The packet count only shows that r2 has forwarded something; `t2-clean` is what proves the transfer works.

## Sim pitfalls

- `nstat` without `-a` prints the change since the last run, so a second run can show nothing.
- The queue drops only on egress: `tc -s qdisc` on the sending interface, not the receiving one.
- Offloads are off on the lab links; with them on, one drop could remove many segments at once.
- A check's own transfers add to h1's `TcpRetransSegs` while the loss is there.
- Port 5202 is for the checks; a learner test on it can make `t2-clean` report `NA`.
- Learners are root on every node. The checks catch common shortcuts (a made-up results file, loss moved elsewhere,
  drop rules, other routes, a changed MTU), not deliberate impersonation: another node's address added somewhere, a
  proxy posing as h2, edited counter files or replaced tools.

## If stuck

- Ask what h1 can know about the network, and what only a router can know.
- Ask the learner to draw the four interfaces that data leaves through, and to check the queue on each.
- After a fix, ask what changed in the numbers, and what should not have changed.
