# Tools cheat sheet

Run these on a lab node. Addresses are from the [example network](concepts/README.md).

## `ip`

| Command | Shows or does |
|---|---|
| `ip -br link`, `ip -br addr` | interfaces, addresses, one per line |
| `ip -s link show eth1` | packet, error and drop counters |
| `ip route`, `ip route get 198.51.100.10` | routes; the choice for one destination |
| `ip neigh` | neighbour (ARP) table |
| `ip -j addr \| jq` | JSON output |
| `ip addr replace 192.0.2.10/24 dev eth1` | set an address |
| `ip route replace 198.51.100.0/24 via 192.0.2.1` | set a route |
| `ip link set eth1 up` | bring a link up |

## Sockets and counters

| Command | Shows |
|---|---|
| `ss -ltnp`, `ss -lunp` | TCP and UDP listeners with processes |
| `ss -ti` | per-connection TCP detail: rtt, cwnd, retrans, mss |
| `nstat -az` | all kernel network counters, as totals |
| `nstat -az TcpRetransSegs` | one counter |

## Wire and path

| Command | Shows |
|---|---|
| `tcpdump -ni eth1 -e` | frames with MAC addresses, without name lookups |
| `tcpdump -ni any icmp` | ICMP on every interface |
| `tcpdump -ni eth1 'tcp port 80'` | one TCP port |
| `tcpdump -Z root -w /root/x.pcap` | save a capture |
| `ping -c3 -W1 <ip>` | reachability, TTL, round-trip time |
| `ping -M do -s 1472 <ip>` | a full 1500 byte packet, no fragmentation |
| `tracepath -n <ip>`, `traceroute -n <ip>` | hops and path MTU |

## Traffic control and filtering

| Command | Shows or does |
|---|---|
| `tc -s qdisc show` | queue disciplines with sent and dropped counts |
| `tc qdisc add dev eth1 root netem delay 20ms loss 1%` | add delay and loss |
| `tc qdisc del dev eth1 root` | remove it |
| `nft -a list ruleset` | rules with handles and counters |
| `conntrack -L`, `-C`, `-S` | entries, count, statistics |
| `conntrack -D -p udp` | delete UDP entries |

## Names

| Command | Shows |
|---|---|
| `getent hosts <name>` | what an application resolves |
| `dig <name>`, `dig +short @<server> <name>` | a DNS answer |

## Routing daemon

| Command | Shows |
|---|---|
| `vtysh -c 'show bgp summary'` | BGP sessions |
| `vtysh -c 'show ip route'` | zebra's routes |
| `vtysh`, then `conf t`, `write memory` | configure and save |

## Load

| Command | Does |
|---|---|
| `iperf3 -s` (server), `iperf3 -c <ip>` | throughput test |
| `iperf3 -c <ip> -n 4M -b 100M` | a fixed, rate-limited transfer |

Keep test traffic small and rate-limited: the VM is shared by all nodes. Manual pages may not be installed in the
node; read them on [man7.org](https://man7.org/linux/man-pages/).
