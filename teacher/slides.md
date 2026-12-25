# Linux & DC Networking: slide outline

Speaker notes are the blockquotes. In M1–M7 show slides 1–2 before the lab and the rest in the debrief: they give
the answer away, diagrams included. In M8 show only slide 1 before the lab. The diagram slide of each module is the
drawing brief for the videos.

## Intro

### 1. What this course is

- Eight labs: M1–M8
- Each lab: a few Linux nodes on virtual links, a fault to find
- You save evidence in `/root/results`

> Set the rule early: diagnose first, change second.

### 2. Real and modelled

- Real: the kernel's routing, TCP, nftables, conntrack, FRR
- Modelled: links are veth pairs, switches are Linux routers
- All nodes share one VM kernel

> Link speeds are the VM's, so no check compares throughput to hardware.

### 3. Trace by layer

- Link, address, route, neighbour
- Path, transport, name
- Then ask: does the reply have a way back?

> This order is the whole course.

## M1: Interfaces, routes, ARP

### 1. Three questions before a packet leaves

- Which route? Which next hop? Which MAC?
- An address creates a connected route
- A router repeats the questions and lowers the TTL

> Ask the class what happens if the next hop does not exist.

### 2. The tool view

- `ip -br addr`, `ip route get <dst>`
- `ip neigh`: `REACHABLE`, `STALE`, `INCOMPLETE`, `FAILED`
- `tcpdump -eni eth1`: frames with MAC addresses

> `ip route get` shows the decision, not the whole table.

### 3. Diagram

- Three boxes in a row: `h1`, `r1`, `h2`
- Line h1–r1 labelled `10.0.1.1/24` and `10.0.1.254/24`
- Line r1–h2 labelled `10.0.2.254/24` and `10.0.2.1/24`
- Arrow from h1 to h2 labelled `TTL 64`, then `TTL 63` after r1
- A dashed arrow from h1 to a ghost box `10.0.1.253`, labelled `ARP: who has? (no reply)`

### 4. The fault

- h1 routes via `10.0.1.253`
- r1's `eth2` has no address
- Two faults, one symptom

> Show this in the debrief only.

### 5. Diagnosis path

- `ip route get`, then ping the next hop
- Read the neighbour state
- On r1, compare addresses with the plan

> A missing address also removes the connected route.

### 6. The fix

- `ip route replace 10.0.0.0/16 via 10.0.1.254 dev eth1`
- `ip addr replace 10.0.2.254/24 dev eth2`
- Ping: TTL 63

> Leave the eth0 default route alone.

### 7. Takeaway

- A wrong next hop is a neighbour problem
- No address, no connected route
- TTL counts routers

> Bridge to names.

## M2: DNS resolution path

### 1. A name is not asked of DNS first

- `getaddrinfo` reads `nsswitch.conf`
- `files` is `/etc/hosts`, `dns` is `resolv.conf`
- The server must listen on port 53

> Order on the `hosts:` line decides who wins.

### 2. The tool view

- `getent hosts`: what applications see
- `dig`: DNS only
- `dig @server`: one server only

> Three commands, three layers.

### 3. Diagram

- Boxes top to bottom inside `c1`: `app`, `getaddrinfo`, `nsswitch.conf`, `/etc/hosts`, `resolv.conf`
- Arrow from `resolv.conf` to box `dns1 :53` (`10.0.53.53`)
- Box `web1` (`10.0.80.80`, `10.0.80.81`) reached from `app` by HTTP on 8080
- A side arrow labelled `dig` entering below `/etc/hosts`

### 4. The fault

- A typo stops dnsmasq
- Wrong nameserver, no `dns` source
- A stale `/etc/hosts` line

> Debrief only. <!-- confirm at G1 -->

### 5. Diagnosis path

- Is the server listening? Read its log
- `dig @server`, `dig`, `getent`
- Read the three files

> Differences between the commands are the clue.

### 6. The fix

- Correct the typo, `dnsmasq --test`, start it
- Fix `resolv.conf` and `hosts: files dns`
- Remove the stale line

> Writing a hosts entry instead is not a fix.

### 7. Takeaway

- Resolution is a chain
- `dig` working proves only part of it
- A local file can hide a correct record

> Ask where caching would add a layer.

## M3: TCP handshake and accept queue

### 1. Three steps and a queue

- SYN, SYN-ACK, ACK
- The kernel finishes, then queues for `accept()`
- Limit: smaller of backlog and `somaxconn`

> The program is not involved yet.

### 2. The tool view

- `ss -ltn`: Recv-Q queued, Send-Q limit
- `nstat -az | grep -i listen`
- `tcpdump` on SYN flags

> Counters, not logs.

### 3. Diagram

- Box `cl` with a burst arrow labelled `64 connects, every 1 s`
- Box `sv` with a funnel labelled `accept queue: min(backlog, somaxconn)`
- Funnel outlet labelled `m3-srv: 1 at a time, about 5 ms`
- Overflow arrow from the funnel labelled `dropped, ListenDrops++`
- Return arrow to cl labelled `retransmit after 1 s`

### 4. The fault

- `backlog=1`, `somaxconn=8`
- Both must change
- No error in any log

> Debrief only. <!-- confirm at G1 -->

### 5. Diagnosis path

- Client log shows slow and failed
- Server counters rise
- Send-Q shows the limit

> Follow the symptom to the counter.

### 6. The fix

- Raise `somaxconn` and the backlog
- Restart the server
- Verify drops stop with the load on

> A new file value does nothing until `listen()` runs again.

### 7. Takeaway

- A healthy log can hide drops
- Know which limit binds
- 1 s delays are retransmits

> Ask where this appears behind a load balancer.

## M4: Loss and retransmits

### 1. TCP hides loss

- Sequence numbers and acknowledgements
- Lost segments are resent
- The transfer finishes, only slower

> That is why loss goes unnoticed.

### 2. The tool view

- `ss -ti`: `retrans`, `lost`, `cwnd`
- `nstat -az TcpRetransSegs`
- `tc -s qdisc`: `dropped`

> Coarse to fine: connection, host, hop.

### 3. Diagram

- Four boxes in a row: `h1`, `r1`, `r2`, `h2`
- Link r1–r2 labelled `WAN, delay 2 ms`
- On r2's side toward h2, a red queue labelled `loss 5%` <!-- confirm at G1 -->
- Data arrows left to right, a return arrow labelled `ACKs with gaps`
- Under h1: `TcpRetransSegs`, under r2: `dropped`

### 4. The fault

- r2 `eth2` drops packets
- r1 `eth2` only delays them
- Only one of the two is a fault

> Debrief only.

### 5. Diagnosis path

- Retransmits say that, not where
- Read drop counters on each router
- Before and after a transfer

> The queue drops on the way out.

### 6. The fix

- Delete the lossy queue on r2
- Keep the WAN delay
- Measure again: under 1% resent <!-- confirm at G1 -->

> Change only what you proved.

### 7. Takeaway

- Both ends see the same symptom
- Per-hop counters localise it
- Delay is not loss

> Contrast random with bursty loss.

## M5: MTU blackhole

### 1. Path MTU discovery

- Packets carry "don't fragment"
- A small link answers with ICMP
- The sender remembers and shrinks

> Without the ICMP, nothing tells the sender.

### 2. The tool view

- `ping -M do -s <payload>` (packet = payload + 28)
- `tracepath -n`, `ip route get`
- `tcpdump -ni any icmp`, `nft list ruleset`

> Bisect the size.

### 3. Diagram

- Four boxes: `h1`, `r1`, `r2`, `h2`
- Link h1–r1 and r2–h2 labelled `1500`, link r1–r2 labelled `1400`
- A 1500 byte packet leaving h2 and stopping at r2
- ICMP "frag needed" arrow from r2 back to h2, crossed out, labelled `nft drop`
- A small packet passing all the way

### 4. The fault

- WAN MTU 1400 (stays)
- r2 drops ICMP unreachable
- Small pages work, 2 MiB hangs

> Debrief only. <!-- confirm at G1 -->

### 5. Diagnosis path

- Which sizes work?
- Who should reply, and to whom?
- Read the rule counter on r2

> The direction of the large data matters.

### 6. The fix

- Let "frag needed" out, or
- Clamp the MSS on a router
- Never lower the hosts' MTU

> Clamping helps TCP only.

### 7. Takeaway

- Ping works is not "network fine"
- Filtering all ICMP breaks TCP
- Know both fixes

> Where do tunnels and VPNs show this?

## M6: Conntrack and nftables

### 1. A stateful firewall

- Every flow is a table entry
- Rules match `ct state`
- Entries expire after a timeout

> Replies pass only if a rule says so.

### 2. The tool view

- `nft -a list chain ...`, counters
- `conntrack -L`, `-C`
- `sysctl net.netfilter.*timeout*`

> The counters tell which rule matched.

### 3. Diagram

- Boxes `cl`, `fw`, `sv` with `eth1` and `eth2` on fw
- SYN arrow cl to sv passing; SYN-ACK arrow back stopping at `eth2`
- Inside fw, a table icon labelled `conntrack: 20 new per second x 3600 s`
- A gauge labelled `budget 1024` <!-- confirm at G1 -->
- A locked door on sv port `2222`

### 4. The fault

- Established rule matches one interface only
- UDP timeout of 3600 s
- The budget fills and new flows drop

> Debrief only. <!-- confirm at G1 -->

### 5. Diagnosis path

- Capture on both interfaces of fw
- Read rule counters
- Read entry lifetimes

> Arithmetic: rate times lifetime.

### 6. The fix

- One rule for both directions
- Shorter UDP timeout
- Delete old entries, then wait

> A new timeout does not touch old entries.

### 7. Takeaway

- Stateful means both directions
- Table size is rate times lifetime
- Never "fix" a firewall by flushing it

> The budget stands in for `nf_conntrack_max`, which is VM-wide.

## M7: BGP leaf-spine

### 1. eBGP in a fabric

- One AS per leaf, one shared by the spines
- TCP port 179, /31 links
- Equal paths give ECMP

> Sessions first, routes second.

### 2. The tool view

- `show bgp summary`, `show bgp neighbors`
- `show ip bgp <prefix>`
- `ip route show <prefix>`

> Three places a route lives.

### 3. Diagram

- Two boxes on top: `spine1`, `spine2` (AS 65000)
- Two boxes below: `leaf1` (AS 65001), `leaf2` (AS 65002)
- Full mesh of four links, labelled `10.255.1.0/31` to `10.255.4.0/31`
- `h1` under leaf1, `h2` under leaf2
- Red crosses on leaf1–spine2 and leaf2–spine1, a single bold path leaf1–spine

### 4. The fault

- Wrong `remote-as` on leaf1
- Password mismatch on leaf2
- `maximum-paths 1` on leaf1

> Debrief only. <!-- confirm at G1 -->

### 5. Diagnosis path

- Which sessions are up?
- An error message, or silence?
- Silence: look below BGP

> Use the healthy session as a reference.

### 6. The fix

- Correct the AS and the password
- `maximum-paths 4`
- `write memory`

> Authentication stays on; no static routes.

### 7. Takeaway

- A NOTIFICATION names the reason
- TCP-MD5 failures are silent
- BGP knowing a path is not the kernel using it

> What would BFD add?

## M8: Incident

### 1. The ticket

- "api.lab.internal times out now and then; big downloads hang"
- No cause given
- SLO: at least 90% good samples over 5 minutes <!-- confirm at G1 -->

> One person types, one keeps notes.

### 2. Triage method

- Symptom, hypothesis, test
- By layer: name, path, size
- Verify each fix before the next

> Debrief only from here.

### 3. Diagram

- Boxes `c1`, `r1`, `r2`, `web1` in a row, `dns1` below `r1`
- Link r1–r2 labelled `WAN 1400`
- Marker 1 on c1's arrow to a ghost `10.0.53.35`, labelled `2 s wait`
- Marker 2 on r2 toward web1: `loss 3%`
- Marker 3 on r2: `ICMP dropped`, with a large packet stopping <!-- confirm at G1 -->

### 4. Three faults

- A dead second resolver (M2)
- Loss on one hop (M4)
- A dropped "frag needed" (M5)

> They are independent.

### 5. Fix without collateral

- Remove the dead server
- Delete the lossy queue
- Let ICMP out or clamp the MSS

> No host MTU changes and no hosts-file entry.

### 6. Holding the SLO

- `cat /run/m8/slo` and `slo.why`
- Good: fast lookup, full download, no loss evidence
- Bad samples age out after 300 s <!-- confirm at G1 -->

> A passing command is not a met SLO.

### 7. The incident report

- Cause, fix, how detected
- A mechanism per cause
- Evidence over story

> Blameless: describe the mechanism.

## Wrap-up

### 1. The toolbox

- `ip`, `ss`, `nstat`, `tc`
- `dig`, `getent`, `tcpdump`
- `nft`, `conntrack`, `vtysh`

> Ask which one each learner would open first, and why.

### 2. Method

- Symptom, evidence, mechanism, fix, proof
- No collateral damage
- Write it down

> Tie back to the M8 report.
