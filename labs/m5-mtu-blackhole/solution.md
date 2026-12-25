# M5 solution

Open a node with `docker exec -it clab-mira-network-m5-mtu-blackhole-<node> bash`
(macOS: see the README).

## Task 1: Measure the path MTU

On h1:

```sh
curl -o /dev/null --max-time 10 http://10.0.2.1:8080/big.bin   # times out
ping -M do -c1 -W1 -s 1372 10.0.2.1                            # works: 1400 byte packet
ping -M do -c1 -W1 -s 1373 10.0.2.1                            # "Frag needed", mtu = 1400, from r1
tracepath -n 10.0.2.1                                          # pmtu 1400
```

For the download direction, h2 is the sender and r2 meets the 1400 byte link. On r2:

```sh
nft list ruleset               # an output rule drops ICMP destination-unreachable, and its counter grows
tcpdump -ni any icmp           # no "need to frag" leaves r2 while h1 downloads
```

On h1:

```sh
printf 'path_mtu=1400\nicmp_dropped_by=r2\n' > /root/results/m5-mtu.txt
```

## Task 2: Make big transfers work

Preferred fix, on r2: let "fragmentation needed" (type 3, code 4) out. Edit `/etc/nftables.conf` so the chain
reads:

```text
chain output {
  type filter hook output priority filter; policy accept;
  icmp type destination-unreachable icmp code frag-needed counter accept
  icmp type destination-unreachable counter drop
}
```

```sh
nft -f /etc/nftables.conf
```

Then on h1 the download completes, and on h2 `ip route get 10.0.1.1` shows `mtu 1400`.

Alternative fix, common in operations: clamp the MSS on a router, so both ends agree on segments that fit. On r1
or r2:

```sh
nft add table inet clamp
nft add chain inet clamp syn '{ type filter hook forward priority mangle; }'
nft add rule inet clamp syn tcp flags syn tcp option maxseg size set rt mtu
```

Clamping helps TCP only; other traffic with "don't fragment" set still needs the ICMP message.

## Apply it all

```sh
mira lab solution --apply
```
