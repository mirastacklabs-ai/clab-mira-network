# M3: TCP handshake and accept queue

Level: L2. A client opens connections to a server in bursts. Some are slow or fail, and the server logs no error.

```sh
mira lab start network/m3
docker exec -it clab-mira-network-m3-tcp-backlog-sv bash
```

The last command opens a shell on `sv`; change the node name for the others. On macOS, add
`--context colima-mira-lab` after `docker` (see [Getting started](https://github.com/mirastacklabs-ai/clab-mira-network/blob/main/docs/guide/getting-started.md#5-open-a-shell-on-a-node)).

## Topology

```text
cl eth1 10.0.3.1/24 ── eth1 10.0.3.2/24 sv
```

`m3-load` on cl opens 64 connections at once, every second. `m3-srv` on sv listens on `10.0.3.2:8080`, and for each
connection sends `ok`, works for about 3 ms and closes, one connection at a time. `eth0` on each node is the
management interface; leave it alone.

| Where | What |
|---|---|
| cl `/run/m3/load.log` | one line per burst: `ts=... sent=... ok=... slow=... fail=...` |
| sv `/run/m3/accepted` | `accepted=<total>` since the server started |
| sv `/etc/m3/srv.conf` | `backlog=<n>`, read when the server starts |
| sv `m3-ctl start\|stop\|restart` | run the server |

`slow` counts connections that needed 900 ms or more; `fail` got no reply within 3 s.

## Background

TCP opens a connection in three steps: SYN, SYN-ACK, ACK. The kernel finishes the handshake by itself and puts the
connection in the listener's **accept queue**, where it waits until the program calls `accept()`. `ss -ltn` shows the
queue of a listening socket: `Recv-Q` is the number waiting now, `Send-Q` is the limit.

When the queue is full the kernel does not tell the program. It drops the client's SYN or final ACK and counts it
(`TcpExtListenOverflows`, `TcpExtListenDrops` in `nstat`). The client either sees an apparently open connection that
stays silent, or sends its SYN again about 1 s later.

Useful tools:

```sh
ss -ltn                      # listeners and their queues
nstat -az | grep -i listen   # drops since the node started
tcpdump -ni eth1 'tcp[tcpflags] & (tcp-syn) != 0'   # SYN and SYN-ACK only
tail -f /run/m3/load.log     # on cl
```

## Task 1: Find the drops

On sv, find the counter that shows the lost connections, and the limit of the listener's queue as it is now,
before you change anything. Save both in `/root/results/m3-diag.txt` on sv:

```text
listen_drops=<n>
queue_limit=<n>
```

## Task 2: Size the accept queue

Make the queue large enough for the bursts, without stopping the load. The drops must stop and the client's
connections must be answered quickly. The server has to read any change you make to its settings.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| The kernel accept queue, SYN-ACK retransmits, `ListenOverflows` and `ListenDrops`, `somaxconn` | A serial server with a fixed 3 ms of work |
| The 1 s client stall from a retransmit | The burst is synthetic and the "wire" is a veth pair |
