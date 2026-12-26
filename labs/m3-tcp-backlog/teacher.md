# M3 teacher notes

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

- Follow a TCP handshake: SYN, SYN-ACK, ACK, and where a connection waits before `accept()`.
- Read the accept queue with `ss -ltn` (Recv-Q queued now, Send-Q the limit).
- Say that the limit is `min(listen() backlog, net.core.somaxconn)`, so both may need to change.
- Find losses that no log reports with `nstat` (`TcpExtListenOverflows`, `TcpExtListenDrops`).
- Explain the 1 s stall of a client as a SYN or SYN-ACK retransmission.

## Concepts by task

- t1: the handshake, the accept queue, kernel counters, `ss` and `tcpdump`.
- t2: `listen()` backlog, `somaxconn` (per network namespace), restarting the server to apply a setting.

## Checks

Ranges are from the CI probe (run 51842613779): 5 broken and 5 fixed deploys on each of amd64 and arm64. The load
sends 64 connections per second and the server works about 3 ms on each. Rows that change only one setting were
measured on arm64 (colima, kernel 7.3).

### t1-diag

`/root/results/m3-diag.txt` on sv needs `listen_drops=n` with `0 < n <=` the live `TcpExtListenDrops` counter and
`queue_limit=1`, and `TcpPassiveOpens` must advance in 2 s (the load is running). Broken: `diag_ok=0` without the
file. Fixed: `diag_ok=1`. A number above the live counter, a wrong limit or a stopped load gives `0`. The counter
only grows, so the value stays valid after the fix.

### t2-queue

Send-Q of the single listener on `10.0.3.2:8080`, owned by a process that runs `/usr/local/bin/m3-srv`, while
connections arrive; `>= 128`. Broken: `queue=1`. Only `somaxconn` raised: `1`. Only the backlog raised: `8`. A file
changed without a restart: `1`. Another program on the port: `NA`. Fixed: `queue=1024`.

### t2-drops

Growth of `TcpExtListenDrops` over 5 s, threshold `< 10`. It is printed only when the same 5 s show at least 160
accepted connections (file and `TcpPassiveOpens`), a peak Recv-Q of at least 10 (sampled every 20 ms: the load really
arrives in bursts, and more than a queue of 8 can hold) and the listener of t2-queue; else `NA`.

| State | drops in 5 s | accepted in 5 s | peak Recv-Q | printed |
|---|---|---|---|---|
| Broken, amd64 | 2396 to 2579 | 107 to 117 | 2 | `NA` |
| Broken, arm64 | 2364 to 2498 | 111 to 119 | 2 | `NA` |
| Fixed, amd64 | 0 | 318 to 353 | 62 to 63 | `drops_5s=0` |
| Fixed, arm64 | 0 | 320 to 407 | 61 to 63 | `drops_5s=0` |
| Only backlog raised | 1473 to 1768 | 345 to 372 | 9 | `NA` |
| Only `somaxconn` raised | 2425 to 2810 | 96 to 110 | 2 | `NA` |
| Load slowed to 10 ms between connects, queue 1 | 0 to 220 | 319 to 322 | 1 to 2 | `NA` |

### t2-slow

The check waits for a load burst to finish (at most 3 s), then sends its own burst of 64 connections (`m3-probe`) and
counts those with no `ok` within 900 ms. Threshold `< 10`. Broken: 61 to 62 (amd64), 61 to 64 (arm64). Fixed: 0 on
both. Only the backlog raised: 54. Only `somaxconn` raised: 61. A stopped load gives `NA`.

To print one measurement of a started lab:

```sh
docker exec <sv container> sh /opt/lab/check-drops.sh 2>&1; docker exec <cl container> sh /opt/lab/check-slow.sh
```

The raw drops and the peak Recv-Q are on stderr.

## Sim pitfalls

- `tcp_syncookies=1` hides SYN-queue overflow, but not accept-queue overflow.
- The 1 s stall of a client is the initial retransmission timeout.
- With `net.ipv4.tcp_abort_on_overflow=1` the client gets a reset instead of a stall. The lab does not set it.
- `nstat` without `-a` shows the change since the last call of the same user, not the total.
- `somaxconn` caps the backlog when `listen()` is called, so a new value needs a restart of the server.
- A client can think it is connected while the server has not queued the connection.
- The checks stop shortcuts, not impersonation by root: a learner who replaces the server or the probe, poses as
  the server, or feeds the counters with connections over loopback can pass them.

## If stuck

- Ask where a connection waits between the handshake and `accept()`, and who can see that place.
- Ask the learner to compare Send-Q with what `srv.conf` asks for, before and after a restart.
- If Send-Q stays small after editing the file, ask which other setting caps it.
