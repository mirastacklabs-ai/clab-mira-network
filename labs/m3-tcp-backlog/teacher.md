# M3 teacher notes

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

Values are from arm64 (colima, kernel 7.3), one lab deploy. The load sends 64 connections per second.

### t1-diag

`/root/results/m3-diag.txt` on sv needs `listen_drops=n` with `0 < n <=` the live `TcpExtListenDrops` counter and
`queue_limit=1`, and `TcpPassiveOpens` must advance in 2 s (the load is running). Broken: `diag_ok=0` without the
file. Fixed: `diag_ok=1`. A number above the live counter, a wrong limit or a stopped load gives `0`. The counter
only grows, so the value stays valid after the fix.

### t2-queue

Send-Q of the listener that belongs to `m3-srv`, `>= 128`, while connections arrive. Broken: `queue=1`. Only
`somaxconn` raised: `1`. Only the backlog raised: `8`. A file changed without a restart: `1`. Fixed: `queue=1024`.

### t2-drops

Growth of `TcpExtListenDrops` over 5 s, printed only when at least 256 connections were accepted (file and
`TcpPassiveOpens`) in the same 5 s, else `NA`. Threshold `< 10`.

| State | drops in 5 s | accepted in 5 s | printed |
|---|---|---|---|
| Broken (6 runs) | 2678 to 3083 | 121 to 130 | `NA` |
| Fixed (6 runs) | 0 | 317 to 321 | `drops_5s=0` |
| Only backlog raised | 1485 | 348 | `drops_5s=1485` |
| Only `somaxconn` raised | 2320 | 104 | `NA` |

### t2-slow

`slow + fail` of the bursts that finish in the next 5 s (at least 4 full bursts). Threshold `< 10`. Broken (6 runs):
314 to 317. Fixed (6 runs): 0. Only one of the two settings raised: 290 to 314. A stopped load gives `NA`.

To print one measurement of both metrics:

```sh
docker exec <sv container> sh /opt/lab/check-drops.sh 2>&1; docker exec <cl container> sh /opt/lab/check-slow.sh
```

The raw drop delta is on stderr when the value is `NA`.

## Sim pitfalls

- `tcp_syncookies=1` hides SYN-queue overflow, but not accept-queue overflow.
- The 1 s stall of a client is the initial retransmission timeout.
- With `net.ipv4.tcp_abort_on_overflow=1` the client gets a reset instead of a stall. The lab does not set it.
- `nstat` without `-a` shows the change since the last call of the same user, not the total.
- `somaxconn` caps the backlog when `listen()` is called, so a new value needs a restart of the server.
- A client can think it is connected while the server has not queued the connection.

## If stuck

- Ask where a connection waits between the handshake and `accept()`, and who can see that place.
- Ask the learner to compare Send-Q with what `srv.conf` asks for, before and after a restart.
- If Send-Q stays small after editing the file, ask which other setting caps it.
