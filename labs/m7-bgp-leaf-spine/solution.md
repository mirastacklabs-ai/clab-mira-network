# M7 solution

Open a node with `docker exec -it clab-mira-network-m7-bgp-leaf-spine-<node> bash`
(macOS: see the README) and `vtysh` on routers.

## Task 1: Fix the session with the wrong AS

On leaf1:

```sh
vtysh -c 'show bgp summary'                 # 10.255.2.1 is not Established
vtysh -c 'show bgp neighbors 10.255.2.1'    # last reset: OPEN Message Error/Bad Peer AS
vtysh -c 'conf t' -c 'router bgp 65001' -c 'neighbor 10.255.2.1 remote-as 65000' -c 'end' -c 'write memory'
```

leaf1 expected AS 65010, but the spines are in AS 65000.

## Task 2: Fix the session that never starts

On leaf2:

```sh
vtysh -c 'show bgp summary'                 # 10.255.3.1 stays Active or Connect
tcpdump -ni eth3 -v port 179                # SYNs with an MD5 option, no answer
nstat -az TcpExtTCPMD5Failure               # segments dropped for a wrong signature
vtysh -c 'show running-config'              # password fabric-1 here
```

On spine1, the neighbour `10.255.3.0` has `password fabric1`. A segment whose MD5 signature does not match is dropped
before TCP or BGP sees it, so neither side logs an error. On leaf2:

```sh
vtysh -c 'conf t' -c 'router bgp 65002' -c 'neighbor 10.255.3.1 password fabric1' -c 'end' -c 'write memory'
```

## Task 3: Use both spines

On leaf1:

```sh
vtysh -c 'show ip bgp 10.0.2.0/24'          # two paths
ip route show 10.0.2.0/24                   # one next hop
vtysh -c 'conf t' -c 'router bgp 65001' -c 'address-family ipv4 unicast' -c 'maximum-paths 4' -c 'end' -c 'write memory'
ip route show 10.0.2.0/24                   # two nexthops
```

On h1:

```sh
ping -c3 10.0.2.1
traceroute -n 10.0.2.1                      # a spine at hop 2, h2 at hop 4
for p in 33434 33435 33436 33437 33438 33439; do traceroute -n -p "$p" 10.254.0.12; done   # both spines at hop 2
printf 'spine_as=65000\nspines_seen=10.255.1.1,10.255.2.1\n' > /root/results/m7-fabric.txt
```

## Apply it all

```sh
mira lab solution --apply
```
