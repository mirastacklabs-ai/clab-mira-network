# M1 teacher notes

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

- Read a routing decision with `ip route get`: next hop, outgoing interface, source address.
- Say why a wrong next hop shows up as a neighbour that never resolves, not as a routing error.
- Say how an interface address creates a connected route, and what its absence breaks.
- Read the TTL of a reply as a count of routers.

## Concepts by task

- t1: routes, next hop, ARP, the neighbour states, MAC addresses.
- t2: interface addresses and connected routes; a host's gateway must exist on its subnet.
- t3: forwarding, TTL, the return path.

## Checks

Values are what each check prints in the broken lab and after the fix.

### t1-gw

Needs `ip route get 10.0.2.1` to go via `10.0.1.254 dev eth1`, a ping reply from that address and a neighbour entry
in `REACHABLE`, `STALE` or `DELAY`. A reply proves the MAC is r1's: r1 drops frames for another MAC. Broken:
`gw_ok=0`. Fixed: `gw_ok=1`.

### t1-mac

Needs `gw_mac` in `/root/results/m1-path.txt` to equal the live neighbour entry. MACs change at every deploy, so a
file from an earlier run fails. Broken: `mac_ok=0`. Fixed: `mac_ok=1`.

### t2-addr

Needs `10.0.2.254/24` on r1's `eth2` and a route to h2 out of `eth2`. Broken: `addr_ok=0`. Fixed: `addr_ok=1`.

### t3-ping

Counts replies from `10.0.2.1` with TTL 63, so an address for h2 put on h1 or r1 does not count. Broken:
`received=0`. Fixed: `received=5`.

### t3-ttl

Needs `ttl=` in the results file to equal the TTL of a live reply, and that TTL to be 63. Broken: `ttl_ok=0`.
Fixed: `ttl_ok=1`.

## Sim pitfalls

- `eth0` is the management interface and holds the default route. A packet with no lab route leaves through it.
- The neighbour entry ages: `STALE` is normal for an idle one.
- `ip` changes are lost on `mira lab reset`, which redeploys the lab.
- The checks stop shortcuts such as a forged results file or an added address, not deliberate impersonation by root:
  another node's address on a node, a proxy posing as the target, or replaced tools and check scripts.

## If stuck

- Ask which next hop h1 uses, then who on the link owns that address.
- Ask the learner to draw the packet's way there and the reply's way back, with the address on each interface.
- Compare `ip -br addr` on all three nodes with the topology in the README.
