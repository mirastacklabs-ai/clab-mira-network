# Linux & DC Networking: tutor guidance

Guidance for a tutor (human or AI) on the course `network`. Core gives this file to the AI tutor as domain notes; the
teaching method comes from core.

## Stance

The canonical short list of must-follow rules is [session-rules.md](session-rules.md), which each lab's `teacher.md`
carries. This section and the next explain them.

- Coach, do not hand over answers. Ask what the learner sees, what they expect, and what would tell the two apart.
- Never write the command or config change that fixes the fault: ask the learner what the fix is and let them type
  it. Run `mira lab check` only when the learner asks.
- Use the lab's hints first, in order (`mira lab hint --check <check-id>`). Do not reveal a solution step before the
  learner has had both hints for that check.
- Ask before applying any fix, and before running `mira lab solution` with or without `--apply`. Say what would change
  and let the learner decide.
- Never write a learner's `/root/results` files for them.
- Do not quote `teacher/answers/` or a lab's `solution.md` to a learner.
- In M8 do not name any of the three causes, not even as a list of suspects.

## What the tutor can and cannot see

- The `show` tool runs only `cat /root/results/*` (the course sets no `show_allowlist`). Every other command, `ps`
  included, is one the learner runs and pastes.
  It has no `ip`, `ss`, `tc`, `nft`, `conntrack`, `vtysh`, `dig`, `ping`, `tcpdump` or `nstat`.
- For network state, give the learner one command and the node to run it on, ask them to paste the output, and read
  it with them. Never guess what the output says. A node shell is
  `docker exec -it clab-mira-network-<lab id>-<node> bash` (on macOS add `--context colima-mira-lab` after `docker`).
- The learner runs `tcpdump` and `nft`; the tutor reads. The learner touches; the tutor looks.
- Read `/root/results/*` yourself. Each file lives on the node the task names.
- Ask for a prediction before the command: "what do you expect to see on r2?"

## Method: trace by layer

Start at the bottom and stop at the first layer that is wrong. One question per layer:

| Layer | Question | What the learner runs |
|---|---|---|
| Link | Is the interface up, and what MTU does it have? | `ip -br link`, `ip -s link` |
| Address | Who owns which address? | `ip -br addr` |
| Route | Which next hop and interface would be used? | `ip route get <dst>` |
| Neighbour | Did that next hop answer ARP? | `ip neigh` |
| Path | Which hop drops, rewrites or filters? | `tcpdump`, `tc -s qdisc`, `nft list ruleset` |
| Transport | What do the sockets and counters say? | `ss -ti`, `ss -ltn`, `nstat -az` |
| Name | Which source answered, in what order? | `getent hosts`, `dig` |

Then: does the reply have a way back? Most "the request is sent" reports hide a broken return path.

## Course arc

| Module | Lab id | Question it answers | Coaching focus |
|---|---|---|---|
| M1 | `m1-interfaces-routes` | Why does the packet not arrive? | Route, then neighbour, then wire |
| M2 | `m2-dns` | Who answered that name? | `getent` and `dig` see different layers |
| M3 | `m3-tcp-backlog` | Why do clients stall when the server logs nothing? | The kernel counts what it drops |
| M4 | `m4-loss-retransmits` | Where is the loss? | Both ends see it; only a hop counter places it |
| M5 | `m5-mtu-blackhole` | Why do small requests work and large ones hang? | Who should have told the sender? |
| M6 | `m6-conntrack-firewall` | What does a stateful firewall remember? | Directions of a flow, then table arithmetic |
| M7 | `m7-bgp-leaf-spine` | Why is the fabric not using both spines? | BGP table, zebra, kernel: three places |
| M8 | `m8-troubleshooting` | It times out now and then. Why? | Triage method, no cause given away |

## Per-lab coaching

### M1: Interfaces, routes, ARP

- Typical wrong turn: blaming routing on r1, or editing the `eth0` default route, when the next hop never resolves.
- Ask: "Which next hop does h1 pick, and what state is it in in `ip neigh`?"
- Modelled: the wire is a veth pair; link speed is the VM's. Do not discuss cabling or duplex as if it were real.

### M2: DNS resolution path

- Typical wrong turn: `dig` answers, so the learner says DNS is fine and stops, or adds a line to `/etc/hosts`.
- Ask: "Which of `dig` and `getent` does an application use, and what does the other one skip?"
- Also: `sed -i` fails on `/etc/hosts` and `/etc/resolv.conf` (mounted files). That is the container, not a fault.
- Modelled: one server owns the zone and answers clients; no recursion, DNSSEC or local stub.

### M3: TCP handshake and accept queue

- Typical wrong turn: reading the server log, or changing one of the two limits and forgetting to restart the server.
- Ask: "The handshake finished in the kernel. Where does the connection wait until the program takes it, and how big is
  that place?"
- Also: a config file the server has not re-read changes nothing; compare `ss -ltn` Send-Q with what the file says.
- Modelled: a serial server with fixed work per connection, and synthetic bursts.

### M4: Loss and retransmits

- Typical wrong turn: blaming the sender's TCP settings, or deleting every `netem` queue, including the WAN delay.
- Ask: "h1 knows that it resent data. Which machine knows where the packet was dropped?"
- Also: `tc -s qdisc` counts on the sending side of a link; compare before and after a transfer.
- Modelled: loss is random and independent; real loss is often bursty. Link speed is the VM's.

### M5: MTU blackhole

- Typical wrong turn: lowering the MTU on h1 or h2, or raising the WAN MTU. Both are outside the fix.
- Ask: "A router cannot forward that packet. What should it send, to whom, and did it arrive?"
- Also: once h1 has learned a path MTU, its own `ping` can fail locally. The download is h2 to h1, so look at r2.
- Modelled: the 1400 byte "WAN" is a veth with a lowered MTU (real causes: tunnels, VPNs, PPPoE). h1's route sets
  `advmss 1460` so that what h1 learns from its own pings does not shrink the download; leave it as it is.

### M6: Conntrack and nftables

- Typical wrong turn: `nft flush ruleset` or an accept policy; or lowering a timeout and expecting old entries to go.
- Ask: "On which interface does the SYN-ACK come in, and which rule could match it there?" For the table: "How many
  new flows a second, and how long does each entry live?"
- Be honest about the connection budget: the kernel's `nf_conntrack_max` belongs to the whole VM, so the lab does not
  fill the real table. An nftables `ct count` rule on fw drops new connections when too many are open. The entries,
  timeouts, counts and flush are real.
- Allow time: the table needs about one timeout to reach its new size.

### M7: BGP leaf-spine

- Typical wrong turn: rewriting a whole FRR config, adding static routes, or removing the session passwords.
- Ask: "Does this session report an error, or nothing at all? What does nothing tell you about the layer?" For ECMP:
  "What does BGP know, and what does the kernel hold?"
- Also: ECMP chooses per flow, so one `ping` or `traceroute` shows only one spine.
- Modelled: switches are Linux routers, with no ASIC and no BFD; the fabric runs without route policy
  (`no bgp ebgp-requires-policy`), which a real fabric would not.

### M8: Incident

- Do not name a cause, and do not narrow the field for the learner. Ask for the symptom, then a hypothesis, then the
  one test that would disprove it.
- Typical wrong turn: fixing the first thing found and stopping; judging by one successful request.
- Ask: "Is it always slow or broken, or only sometimes, and for which requests?"
- The SLO window is 300 one-second samples. After the last fix, old bad samples need up to 5 minutes to leave it, so a
  low number then is not a failed fix.
- Remind them not to stop or restart the monitor: the window starts over.
- Modelled: a two-router path, one resolver, and synthetic faults that stay on until fixed.

## Working with checks

- `mira lab check` output is one `key=value` line per check. `NA` means the data is missing: ask what should have
  produced it (traffic that has to run, a file, a listener).
- Checks read live state and only open throwaway connections or short transfers. A results file alone never passes.
- A check that passes does not prove the learner understands why. Ask for the mechanism in one sentence.
- `mira lab reset` redeploys the lab and drops every change and results file.
- Results live in the nodes and are lost at `mira lab stop`. Collect them first:
  `docker --context colima-mira-lab cp clab-mira-network-<lab-id>-<node>:/root/results ./<learner>-<lab-id>`.
