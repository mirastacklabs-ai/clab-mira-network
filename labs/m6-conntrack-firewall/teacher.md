# M6 teacher notes

## Learning goals

- Explain why a reply passes a drop-by-default firewall only through a rule on `ct state established,related`.
- Read the conntrack table: entries, states, remaining lifetime, count.
- Say why the table size is the rate of new flows times the entry lifetime.
- Say why a new timeout does not change entries that exist.

## Concepts by task

- t1: forward hook, chain policy, `ct state`, rule handles, counters, both directions of a flow.
- t2: conntrack timeouts per network namespace, unreplied UDP, `conntrack -L/-C/-D`, connection limits.

## Checks

Values are what each check prints in the broken lab and after the fix.

### t1-web

Needs `10.0.2.1` to be routed through `10.0.1.254` and the page to start with `m6-web ok`, on a socket bound to
`eth1`, so replies that sv sends around the firewall over `eth0` do not count.

Measured on arm64: `web_ok=0` broken, `web_ok=1` fixed.

### t1-admin

Needs port 8080 to connect and port 2222 to time out in the same check. A refused connect (no listener) does not
count, and neither does a silent port while nothing gets through.

Measured: `admin_blocked=0` broken (nothing gets through), `admin_blocked=1` fixed, `0` with an allow-all ruleset.

### t1-policy

Needs a forward hook with `policy drop`, the budget rule first with `over 1024` or more, no jump or goto, and every
accept rule matching on `ct state` or a destination port.

Measured: `policy_ok=1` in the broken lab (the fault leaves the policy and the budget alone) and after the fix,
`0` with a flushed ruleset, `policy accept`, an unconditional accept, `iif "eth2" accept` or no budget rule.

### t2-headroom

Needs the telemetry rule's counter to advance by at least 20 in 2 s, then at most 512 entries (half the budget).
Expired entries are evicted before counting. `NA` when no telemetry is accepted.

Measured: broken, the table holds 1024 entries (5 readings) and the check prints `NA` because no telemetry is
accepted; fixed with a 10 s timeout, `ct_count` 211 to 216. With the leaker stopped: `NA`.

### t2-steady

Growth of the entry count over 6 s while the telemetry counter advances by at least 60; `NA` otherwise. Passes
under 40: broken is about 120 (20 flows a second), fixed about 0.

Measured: broken with room in the table, `ct_growth_6s` 119 to 121 (5 readings), and `NA` with the budget used up;
fixed, -2 to 1 (6 readings). With the leaker stopped or telemetry untracked: `NA`.

### t2-cause

Needs `udp_timeout_was=3600` in `/root/results/m6-ct.txt` and a live UDP timeout of 60 s or less.

Measured: `cause_ok=0` broken, `1` fixed, `0` for `udp_timeout_was=30` or a live timeout of 3600.

## Sim pitfalls

- The budget is an nftables `ct count` rule, not `nf_conntrack_max`, which belongs to the whole VM.
- With the budget used up, a correct forward rule still drops new connections until entries are removed.
- Reloading `/etc/nftables.conf` restores the fault in task 1 and restarts the budget's own count and the counters;
  the entries stay.
- `conntrack -C` includes expired entries the kernel has not collected yet; `conntrack -L` drops them.
- Timeouts of 30 s or more settle above 512 entries at this rate, so the headroom check fails although the
  timeout check passes.

## If stuck

- For t1, follow one SYN and its SYN-ACK with `tcpdump -ni any` on fw and name the interface each arrives on.
- For t2, ask how many entries 20 new flows a second make if each lives for an hour.
- Ask what `conntrack -L -p udp` shows in the third column before and after the sysctl change.
