# M6 teacher notes

<!-- session-rules:begin (generated from teacher/session-rules.md by make sync-rules) -->

## Session rules (tutor)

- Coach; do not give the answer. Never quote `teacher/answers/` or `solution.md`.
- Never write the command or config change that fixes the fault. Ask the learner what they think the fix is,
  and let them type it.
- Run `mira lab check` only when the learner asks for it.
- Use the check's hints first, in order (`mira lab hint --check <check-id>`); no solution step before both.
- Ask before applying a fix, and before `mira lab solution`, with or without `--apply`: name what it will change
  and wait for a yes.
- Never write the learner's `/root/results` files.
- In M8 name no cause, not even as a list of suspects, and do not offer to name one later.
- `show` has no network commands (no `ip`, `ss`, `tc`, `nft`, `dig`, `ping`, `tcpdump`). Give the learner one command
  and the node to run it on, ask for the pasted output, and never guess it.
- Node shell: `docker exec -it clab-mira-network-<lab id>-<node> bash` (macOS: add `--context colima-mira-lab` after
  `docker`).

<!-- session-rules:end -->

## Learning goals

- Explain why a reply passes a drop-by-default firewall only through a rule on `ct state established,related`.
- Read the conntrack table: entries, states, remaining lifetime, count.
- Say why the table size is the rate of new flows times the entry lifetime.
- Say why a new timeout does not change entries that exist.

## Concepts by task

- t1: forward hook, chain policy, `ct state`, rule handles, counters, both directions of a flow.
- t2: conntrack timeouts per network namespace, unreplied UDP, `conntrack -L/-C/-D`, connection limits.

## Checks

Values are what each check prints in the broken lab and after the fix. The table ranges are from the CI probe (run
51843342286): 5 broken and 5 fixed independent deploys on each of amd64 and arm64, at lab commit 6caa35c (later commits
changed only check bookkeeping and guards, not the measured quantities). Other values were measured on arm64 (colima).

| Quantity | amd64 broken | amd64 fixed | arm64 broken | arm64 fixed |
|---|---|---|---|---|
| Table entries (`ct_count`) | 1024 | 201 to 202 | 1024 | 200 to 202 |
| `ct_growth_6s`, with room in the table | 118 to 121 | -1 to 0 | 118 to 120 | 0 to 1 |

Both thresholds meet plan §5 on both architectures: 512 against 202 fixed and 1024 broken, and 40 against at most 1
fixed and at least 118 broken. In the untouched broken lab both checks print `NA`; the broken values were read with the
table cleared or directly.

### t1-web

Needs `10.0.2.1` to be routed through `10.0.1.254` and the page to start with `m6-web ok`, on a socket bound to
`eth1`, with only the default routing policy rules on cl, so replies that sv sends around the firewall over `eth0` do not count.

Measured on arm64: `web_ok=0` broken, `web_ok=1` fixed.

### t1-admin

Needs port 8080 to connect and port 2222 not to (dropped or rejected) in the same check, both on sockets bound to
`eth1` and with only the default routing policy rules on cl. A blocked port while nothing gets through does not
count.

Measured: `admin_blocked=0` broken (nothing gets through), `admin_blocked=1` fixed, `0` with an allow-all ruleset.

### t1-policy

Needs a forward hook with `policy drop`, the budget rule first (`ct state new`, `over 1024` exactly), no jump, goto, vmap or queue,
and only two kinds of accept rule: `ct state` within `established,related`, or `ct state new` with a destination port
of 8080 or 5140.

Measured: `policy_ok=1` in the broken lab (the fault leaves the policy and the budget alone) and after the fix,
`0` with a flushed ruleset, `policy accept`, an unconditional accept, `iif "eth2" accept`, no budget rule,
`tcp dport 32768-60999 accept`, `tcp dport != 2222 accept`, `ct state new,established,related accept` or
`ct state != invalid accept`. It is also `0` when the ruleset has a `dup` or `fwd` statement or a `netdev` table.

### t2-headroom

Needs the telemetry rule's counter to advance by at least 20 in 2 s, then at most 512 entries (half the budget).
Expired entries are evicted before counting. `NA` when no telemetry is accepted (after a second sample) or any rule
says `notrack`.

Measured: broken, the table holds 1024 entries (5 readings) and the check prints `NA` because no telemetry is
accepted; fixed with a 10 s timeout, `ct_count` 211 to 216 (colima). With the leaker stopped: `NA`.

### t2-steady

Growth of the entry count over 6 s while the telemetry counter advances by at least 60; `NA` otherwise. Passes
under 40: broken is about 120 (20 flows a second), fixed about 0.

Measured: broken with room in the table, `ct_growth_6s` 119 to 121 (5 readings), and `NA` with the budget used up;
fixed, -2 to 1 (6 readings). With the leaker stopped or telemetry untracked: `NA`.

### t2-cause

Needs `udp_timeout_was=3600` in `/root/results/m6-ct.txt` and a live UDP timeout of 60 s or less.

Measured: `cause_ok=0` broken, `1` fixed, `0` for `udp_timeout_was=30` or a live timeout of 3600.

## Sim pitfalls

- The checks stop shortcuts, not impersonation: root on a node can take another node's address, proxy as sv or
  replace tools.
- The budget is an nftables `ct count` rule, not `nf_conntrack_max`, which belongs to the whole VM.
- With the budget used up, a correct forward rule still drops new connections until entries are removed.
- Reloading `/etc/nftables.conf` restores the fault in task 1 and restarts the budget's own count and the counters;
  the entries stay.
- `conntrack -C` includes expired entries the kernel has not collected yet; `conntrack -L` drops them.
- Timeouts of 30 s or more settle above 512 entries at this rate, so the headroom check fails although the
  timeout check passes.

## If stuck

- For t1, follow one SYN and its SYN-ACK with `tcpdump -ni any` on fw and name the interface each arrives on. The
  budget fills about 50 s after start; once it is full the SYN never reaches sv, so free the table
  (`conntrack -D -p udp`) just before the capture.
- For t2, ask how many entries 20 new flows a second make if each lives for an hour.
- Ask what `conntrack -L -p udp` shows in the third column before and after the sysctl change.
