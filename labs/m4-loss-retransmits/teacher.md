# M4 teacher notes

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

Values are what each check prints in the broken lab and after the fix, measured on arm64 (colima-mira).

### t1-hop

Needs `hop=r2` and `dev=eth2` in `/root/results/m4-hop.txt` (any case), and at least one retransmitted segment on h1,
so a file written before any traffic fails. Broken: `hop_ok=0`. Fixed: `hop_ok=1`.

### t1-retrans

Needs `retrans=` to be at least 1 and at most h1's live `TcpRetransSegs`. Any count the learner read passes, because
the counter only grows. Broken: `retrans_ok=0`. Fixed: `retrans_ok=1`.

### t2-clean

Sends at least 4 MiB to h2's port 5202, capped at 100 Mbit/s, and divides the retransmitted segments by the segments
that arrived (bytes received / 1448). Under loss iperf3 ends the test with data still queued, so bytes sent would
understate the rate. With `-b`, iperf3 can overshoot the size, up to about 12 MiB in one second. Threshold 1.0.
Measured over 12 broken runs: 4.59 to 6.60. Over 15 fixed runs: 0.00 to 0.02. `NA` means the transfer did not run
(port busy, or a path that passes no data).

### t2-wan

Needs netem at the root of r1's `eth2` with a delay of 1 ms or more and no loss setting above zero. Broken:
`wan_ok=1` (the delay is there from the start, and must stay). Fixed: `wan_ok=1`.

### t2-path

Needs no netem loss above zero on any r2 interface (random, state or Gilbert-Elliott), `ip_forward=1` and a
non-zero `IpForwDatagrams`. Broken: `path_ok=0`. Fixed: `path_ok=1`. Drops made some other way (an `nft` rule, loss
on r1 or h1) are caught by `t2-clean`: measured 3.95 to 5.84.

## Sim pitfalls

- `nstat` without `-a` prints the change since the last run, so a second run can show nothing.
- The queue drops only on egress: `tc -s qdisc` on the sending interface, not the receiving one.
- Offloads are off on the lab links; with them on, one drop could remove many segments at once.
- A check's own transfer adds to h1's `TcpRetransSegs` while the loss is there.
- Port 5202 is for the checks; a learner test on it can make `t2-clean` report `NA`.

## If stuck

- Ask what h1 can know about the network, and what only a router can know.
- Ask the learner to draw the four interfaces that data leaves through, and to check the queue on each.
- After a fix, ask what changed in the numbers, and what should not have changed.
