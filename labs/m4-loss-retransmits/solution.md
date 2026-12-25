# M4 solution

Open a node with `docker exec -it clab-mira-network-m4-loss-retransmits-<node> bash`
(macOS: see the README).

## Task 1: Find the lossy hop

On h1:

```sh
iperf3 -c 10.0.2.1 -n 4M -b 100M     # the Retr column is not 0
nstat -az TcpRetransSegs             # the host's total
```

On r1 and then on r2:

```sh
tc -s qdisc show                     # look at "dropped" on each netem queue
```

r1's `eth2` has a netem queue that only delays and drops nothing. r2's `eth2`, toward h2, has `loss 5%` and a
`dropped` count that grows with each transfer. Save on h1, with your own count:

```sh
n=$(nstat -asz TcpRetransSegs | awk '$1 == "TcpRetransSegs" { print $2 }')
printf 'hop=r2\ndev=eth2\nretrans=%s\n' "$n" > /root/results/m4-hop.txt
```

## Task 2: Remove the loss

On r2:

```sh
tc qdisc del dev eth2 root
```

Leave r1 alone: its delay is the WAN. Then on h1, `iperf3 -c 10.0.2.1 -n 4M -b 100M` shows `Retr` at or near 0.

## Apply it all

```sh
mira lab solution --apply
```
