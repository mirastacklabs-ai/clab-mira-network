# M8 solution

Open a node with `docker exec -it clab-mira-network-m8-troubleshooting-<node> bash`. Work from the symptoms: `/run/m8/slo.why` on c1 lists which of them a
sample failed.

## Task 1: Make names resolve fast every time

On c1:

```sh
for i in 1 2 3 4 5 6; do time getent ahostsv4 api.lab.internal; done   # some take 1 or 2 s
cat /etc/resolv.conf                                             # two servers, rotate
dig +short +time=1 +tries=1 @10.0.53.53 api.lab.internal         # answers
dig +short +time=1 +tries=1 @10.0.53.35 api.lab.internal         # times out
printf 'nameserver 10.0.53.53\noptions timeout:2 attempts:1\n' > /etc/resolv.conf
```

`options rotate` makes each lookup start at a different server, so a dead one is hit now and then.

## Task 2: Stop losing packets

On c1, `nstat -az TcpExtTCPOFOQueue` before and after a download shows segments arriving after a gap. Until Task 3
is fixed the download hangs and the counter stays flat, so fix Task 3 first. The loss is
somewhere between web1 and c1, so look at the queue of each interface that sends towards c1:

```sh
tc -s qdisc        # on r2: netem loss 3% on eth1, with a drop count
tc qdisc del dev eth1 root   # on r2
```

## Task 3: Make big downloads work

From c1, `curl http://10.0.2.10:8080/health` works and `/blob.bin` hangs. The path MTU is 1400 (the WAN):

```sh
ping -M do -c1 -W1 -s 1372 10.0.2.10    # c1: works
ping -M do -c1 -W1 -s 1472 10.0.2.10    # c1: does not
nft list ruleset                        # r2: the output chain drops destination-unreachable
```

r2 has to send "fragmentation needed" back to web1, and its own output chain drops it. On r2, allow that message and
keep the rest of the rule:

```sh
cat > /etc/nftables.conf <<'CONF'
table inet edge
delete table inet edge
table inet edge {
  chain output {
    type filter hook output priority filter; policy accept;
    icmp type destination-unreachable icmp code frag-needed counter accept
    icmp type destination-unreachable counter drop
  }
}
CONF
nft -f /etc/nftables.conf
```

Deleting the whole table also lets big downloads work, but r2 then answers with every other ICMP error again, which
`t3-edge` refuses. Clamping the MSS on a router (`tcp flags syn tcp option maxseg size set rt mtu`) also works. Do not lower an MTU on
c1 or web1, or turn on `tcp_mtu_probing` there.

## Task 4: Hold the SLO and report

```sh
cat /run/m8/slo            # on c1; wait for window_s=300 and good_pct of 90 or more
tail /run/m8/slo.why
cat > /root/results/m8-incident.txt <<'TXT'
cause_1=resolv.conf lists a dead nameserver and rotates to it
cause_2=netem packet loss on r2 eth1
cause_3=r2 drops the ICMP frag-needed message, so the path MTU of 1400 is never learned
fix_1=keep only nameserver 10.0.53.53
fix_2=delete the netem qdisc
fix_3=accept ICMP frag-needed in the r2 output chain
TXT
```

Old bad samples age out of the window, so the SLO needs about 5 minutes after the last fix.

## Apply it all

```sh
mira lab solution --apply
```

The last step waits for the SLO window, up to 10 minutes.
