# The example network

The concept pages use one small network. It is **not** any lab's network; addresses are from the ranges reserved for
documentation.

```text
alpha eth1 192.0.2.10/24 ── eth1 192.0.2.1  gw  198.51.100.1 eth2 ── eth1 198.51.100.10/24 beta
```

`alpha` and `beta` are hosts, `gw` is a router with `net.ipv4.ip_forward=1`. Run each command on the node named in the
comment. Names use the reserved domain `example.test`.

Each page has: the idea, the tools, what healthy looks like, and further reading.
