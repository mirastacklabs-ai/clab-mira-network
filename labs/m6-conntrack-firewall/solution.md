# M6 solution

Open a node with `docker exec -it clab-mira-network-m6-conntrack-firewall-<node> bash`.

## Task 1: Let the replies back

On fw, `tcpdump -ni any port 8080` shows the SYN reaching sv and the SYN-ACK coming back in on `eth2` but never
leaving `eth1`. The established rule matches `iif "eth1"` only:

```sh
nft -a list chain inet filter forward     # note the handle of the established rule
nft replace rule inet filter forward handle <N> ct state established,related counter name established accept
```

If the budget is used up (the `budget` counter rises), new connections are still dropped. Free the table and go on
to Task 2 before it fills again:

```sh
conntrack -D -p udp
curl --max-time 3 http://10.0.2.1:8080/   # on cl: m6-web ok
```

## Task 2: Stop the table filling

On fw:

```sh
conntrack -L -p udp | head                # thousands of seconds left, one entry per datagram
sysctl net.netfilter.nf_conntrack_udp_timeout net.netfilter.nf_conntrack_udp_timeout_stream   # 3600
echo udp_timeout_was=3600 > /root/results/m6-ct.txt
sysctl -w net.netfilter.nf_conntrack_udp_timeout=10 net.netfilter.nf_conntrack_udp_timeout_stream=10
conntrack -D -p udp                       # existing entries keep the old deadline
watch -n1 conntrack -C                    # settles near 20 flows/s x 10 s = 200
```

The table size is the rate of new flows times the lifetime of an entry. At 20 flows a second, 30 s already means 600
entries, more than half the budget, and 60 s means 1200, more than all of it.

## Apply it all

```sh
mira lab solution --apply
```
