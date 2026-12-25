# M3 solution

Open a node with `docker exec -it clab-mira-network-m3-tcp-backlog-<node> bash`
(macOS: see the README).

## Task 1: Find the drops

On sv:

```sh
nstat -az | grep -i listen     # TcpExtListenOverflows, TcpExtListenDrops
ss -ltn 'sport = :8080'        # Send-Q 1
tail -n 3 /var/log/m3-srv.log  # no errors
printf 'listen_drops=%s\nqueue_limit=1\n' "$(nstat -asz TcpExtListenDrops | awk '/Drops/ {print $2}')" \
  > /root/results/m3-diag.txt
```

The drop counter only grows, so the value read before the fix stays valid.

## Task 2: Size the accept queue

The limit is `min(listen() backlog, net.core.somaxconn)`. The server asks for `backlog=1` and the kernel caps it at
`somaxconn=8`, so both have to change:

```sh
sysctl -w net.core.somaxconn=4096
printf 'backlog=1024\n' > /etc/m3/srv.conf
m3-ctl restart
ss -ltn 'sport = :8080'        # Send-Q 1024
nstat TcpExtListenDrops; sleep 5; nstat TcpExtListenDrops
```

On cl, `tail /run/m3/load.log` then shows `slow=0 fail=0`.

## Apply it all

```sh
mira lab solution --apply
```
