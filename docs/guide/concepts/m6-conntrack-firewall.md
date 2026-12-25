# M6: nftables and connection tracking

## The idea

**nftables** filters packets with tables, chains and rules. A chain hooked at `forward` sees routed traffic;
`input` sees traffic for the node itself. Rules are read in order, and the chain's **policy** applies when none
matches. Counters show which rule is hit.

**Connection tracking** (conntrack) remembers each flow. A rule can match its state: `new`, `established` (seen in
both directions) or `related`. A stateful firewall usually accepts traffic of known flows first, then lists what may
start.

Every flow takes a table entry until a timeout expires. The size of the table is roughly new flows per second times
the lifetime. A changed timeout applies when an entry is next refreshed; old entries keep their old deadline until
they expire or are deleted.

## Tools

```sh
# gw
nft -a list ruleset                        # rules with handles and counters
nft list counters                          # named counters
conntrack -L                               # entries with remaining seconds
conntrack -C                               # number of entries
conntrack -S                               # per-CPU statistics
sysctl -a 2>/dev/null | grep nf_conntrack  # timeouts
```

A small example ruleset for a web server protecting itself:

```text
table inet demo {
  chain input {
    type filter hook input priority filter; policy drop;
    ct state established,related counter accept
    iif lo accept
    tcp dport 443 ct state new counter accept
  }
}
```

Edit one rule with `nft replace rule inet demo input handle <n> ...`. `nft flush ruleset` removes every rule,
including the protection.

## What healthy looks like

- Wanted traffic works in both directions; everything else is still blocked.
- The counters of the accept rules grow with the traffic you expect.
- The entry count levels off well below the limit instead of climbing.

## Further reading

- `man 8 nft`, `man 8 conntrack`, the [nftables wiki](https://wiki.nftables.org/)
- [kernel conntrack sysctls](https://docs.kernel.org/networking/nf_conntrack-sysctl.html)
