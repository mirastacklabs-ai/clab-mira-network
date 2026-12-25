# M5 teacher notes

## Learning goals

- Recognise a path MTU blackhole: small requests work, large transfers stall.
- Measure a path MTU with `ping -M do` or `tracepath`, and say why the payload is 28 bytes less than the packet.
- Explain path MTU discovery and what breaks when ICMP "fragmentation needed" is filtered.
- Choose between the two fixes: deliver the ICMP message, or clamp the MSS on a router.

## Concepts by task

- t1: MTU, the "don't fragment" bit, ICMP type 3 code 4, `tracepath`, the route cache.
- t2: TCP MSS and the handshake, segment retransmission, nftables chains and counters, MSS clamping.

## Checks

Values are what each check prints in the broken lab and after the fix, measured on arm64. amd64 is covered by CI.

### t1-pmtu

Needs `path_mtu=1400` in `/root/results/m5-mtu.txt` on h1 and a live `ping -M do -s 1372` reply from h2. Broken: `pmtu_ok=0`. Fixed: `pmtu_ok=1`.

### t1-where

Needs `icmp_dropped_by=r2` in the same file and a live ping reply from h2. Broken: `where_ok=0`. Fixed: `where_ok=1`.

### t2-big

Downloads `big.bin` with a 10 s limit. Needs 2097152 bytes, the served sha256, and at least that many bytes received
on h1's `eth1`, so a route through the management network does not count. Broken: `big_ok=0` in 5 of 5 runs (timeout after 10 s with 0 bytes). Fixed: `big_ok=1` in 5 of 5 runs.

### t2-wan

Reads the MTU of r2's `eth1`, which must stay 1400. Broken and fixed: `wan_mtu=1400`; `1500` after raising it.

### t2-hosts

On h2: MTU 1500, `tcp_mtu_probing` 0, `ip_no_pmtu_disc` 0, no route with an `mtu`, `window` or `advmss`, the route to h1 through
r2, and no nftables rule rewriting the MSS or the DF bit. The learned path MTU of the route cache is allowed: after
the ICMP fix h2 shows `mtu 1400` in `ip route get 10.0.1.1`, an exception that expires, not a configured lock. Broken and fixed without workarounds: `hosts_ok=1`; `0` with a workaround.

### t2-h1

The same on h1, whose route to the lab must keep `advmss 1460` as set at start. Broken and fixed without workarounds: `h1_ok=1`; `0` with a workaround.

## Sim pitfalls

- h1's route carries `advmss 1460`. Without it, the path MTU that h1 learns from r1 while bisecting would lower the
  MSS it advertises, and the download would work for ten minutes with nothing fixed.
- h1 learns the path MTU from r1, so after one failed probe `ping` reports "message too long" locally.
- h2's learned path MTU expires after ten minutes. `mira lab reset` also clears it.
- A rule on r2 or r1 that clears the DF bit would also let the download through, by fragmenting.

## If stuck

- Ask which sizes work, and in which direction the large packets travel.
- Ask who should tell h2 that its packet is too big, and how the learner would see that message.
- Have the learner compare the `nft list ruleset` counters on r2 before and after a download.
