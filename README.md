# Linux & DC Networking

A lab course on Linux and data-centre networking for [mira](https://github.com/mirastacklabs-ai/mira-lab-core):
interfaces, routes and ARP, DNS, TCP, MTU, nftables and conntrack, and BGP fabrics, taught by fixing faults in
running containers. It is the networking prerequisite for the RDMA course.

You learn to:

- trace a packet: interface, route, ARP, wire;
- debug DNS end to end (`nsswitch.conf`, `resolv.conf`, resolver);
- read TCP state, retransmits and backlog with `ss` and `tcpdump`;
- diagnose MTU blackholes and conntrack exhaustion;
- build and troubleshoot a BGP leaf-spine fabric with FRR.

## Install

1. Install `mira` v0.3.0 or later from the
   [mira-lab-core releases](https://github.com/mirastacklabs-ai/mira-lab-core/releases).
2. On macOS, run `mira vm up`: it creates core's Colima lab VM (`mira-lab`) and `mira` uses it from then on (see the
   mira-lab-core README). On Linux, a Docker engine is enough.
3. Add the course and start the first lab:

```sh
mira course add network
mira lab start network/m1
mira lab check
```

## Labs

| Lab id | Alias | Level | The symptom |
|---|---|---|---|
| `m1-interfaces-routes` | `m1` | L1 | Two hosts behind a router cannot reach each other |
| `m2-dns` | `m2` | L2 | An application cannot resolve a name |
| `m3-tcp-backlog` | `m3` | L2 | A server under load loses connection attempts |
| `m4-loss-retransmits` | `m4` | L2 | Transfers are slow and TCP keeps resending |
| `m5-mtu-blackhole` | `m5` | L3 | Small requests work, large transfers hang |
| `m6-conntrack-firewall` | `m6` | L3 | Some traffic is dropped by a firewall |
| `m7-bgp-leaf-spine` | `m7` | L3 | A leaf-spine fabric has sessions down and missing paths |
| `m8-troubleshooting` | `m8` | L4 | "Requests time out now and then" |

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| The Linux network stack: netns, veth, `tc`, nftables, conntrack | Link speed, which the VM sets |
| FRR (BGP), `tcpdump`, `ss`, `dig` | ASIC behaviour and optics |
| Loss and delay made with `tc netem` | Real WAN conditions |

Every lab node is a container. Containers share the lab VM's kernel; each node has its own network namespace.

## Documentation

- [Learner guide](docs/guide/README.md)
- [Getting started](docs/guide/getting-started.md)
- [AI tutor](docs/guide/ai-tutor.md)
- [Troubleshooting](docs/guide/troubleshooting.md)

## License

Apache-2.0, see [LICENSE](LICENSE). Development notes are in `CONTRIBUTING.md` in the repository.
