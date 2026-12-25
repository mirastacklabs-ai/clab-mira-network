# M4: Loss and retransmits

## The idea

TCP numbers its bytes and the receiver acknowledges them. Missing acknowledgements make the sender send again
(fast retransmit, or a timeout). The transfer still completes, only slower, and the sender shrinks its congestion
window. Both ends of a path see the same effect wherever the loss is. To find **where**, read the drop counters of
each hop.

`tc` controls a queueing discipline (qdisc) on the way **out** of an interface. `netem` is a qdisc that adds delay,
loss and other impairments, so it can stand in for a long or bad link. Delay and loss are separate settings.

## Tools

```sh
# alpha, while a transfer runs (beta runs: iperf3 -s)
iperf3 -c 198.51.100.10                  # Retr column: resent segments
ss -ti dst 198.51.100.10                 # retrans, lost, cwnd, rtt
nstat -az TcpRetransSegs                 # total since the node started
# gw
tc -s qdisc show                         # per interface: sent, dropped
ip -s link                               # interface counters
```

Practise on your own node, then remove it:

```sh
tc qdisc add dev eth1 root netem delay 20ms loss 1%
tc qdisc del dev eth1 root
```

## What healthy looks like

- Retransmits are few compared with segments sent, and `dropped` does not grow during a transfer.
- Round-trip time matches the path's delay and stays steady.
- Throughput does not collapse when you repeat the test.

Compare counters before and after one transfer; an old total tells you little.

## Further reading

- [RFC 5681](https://www.rfc-editor.org/rfc/rfc5681) (congestion control),
  [RFC 6298](https://www.rfc-editor.org/rfc/rfc6298) (retransmission timer),
  [RFC 8985](https://www.rfc-editor.org/rfc/rfc8985) (RACK)
- `man 8 tc`, `man 8 tc-netem`, `man 1 iperf3`
