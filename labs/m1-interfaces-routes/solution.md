# M1 solution

Open a node with `docker exec -it clab-mira-network-m1-interfaces-routes-<node> bash`
(macOS: see the README).

## Task 1: Fix h1's next hop

On h1:

```sh
ip route get 10.0.2.1          # via 10.0.1.253
ping -c1 -W1 10.0.1.253; ip neigh   # FAILED: nobody has that address
ip route replace 10.0.0.0/16 via 10.0.1.254 dev eth1
ping -c1 10.0.1.254
ip neigh show 10.0.1.254       # lladdr ... REACHABLE
echo "gw_mac=$(ip -j neigh show 10.0.1.254 | jq -r '.[0].lladdr')" > /root/results/m1-path.txt
```

## Task 2: Give r1 its missing address

On r1, `ip -br addr` shows no IPv4 address on `eth2`:

```sh
ip addr replace 10.0.2.254/24 dev eth2
ip route get 10.0.2.1          # dev eth2
```

## Task 3: Prove the path

On h1:

```sh
ping -c3 10.0.2.1              # ttl=63
echo "ttl=63" >> /root/results/m1-path.txt
```

h2 sends its reply with TTL 64 and r1 lowers it to 63.

## Apply it all

```sh
mira lab solution --apply
```
