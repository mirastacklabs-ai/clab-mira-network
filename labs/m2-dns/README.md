# M2: DNS resolution path

Level: L2. A client cannot reach a web server by name.

```sh
mira lab start network/m2
docker exec -it clab-mira-network-m2-dns-c1 bash
```

The last command opens a shell on `c1`; change the node name for the others. On macOS, add
`--context colima-mira-lab` after `docker` (see [Getting started](https://github.com/mirastacklabs-ai/clab-mira-network/blob/main/docs/guide/getting-started.md#5-open-a-shell-on-a-node)).

## Topology

```text
c1 eth1 10.0.53.1/24 ── eth1 10.0.53.53/24 dns1    resolver (dnsmasq)
c1 eth2 10.0.80.1/24 ── eth1 10.0.80.80/24 web1    web server, port 8080 (also 10.0.80.81)
```

The plan of the lab zone:

| Name | Address |
|---|---|
| `web.lab.internal` | 10.0.80.80 |
| `api.lab.internal` | 10.0.80.81 |

`http://web.lab.internal:8080/` should return a page that starts with `m2-web ok`. The running lab does not match this
plan. `eth0` on each node is the management interface; leave it alone.

## Background

An application turns a name into an address with `getaddrinfo`, a C library call. It does not go straight to DNS:

1. `/etc/nsswitch.conf`, line `hosts:`, lists the sources and their order. `files` means `/etc/hosts`; `dns` means a
   DNS server.
2. `/etc/resolv.conf` names that server (`nameserver <address>`).
3. The server has to be running and listening on port 53.

Two tools look at different layers. `getent hosts <name>` follows the whole path, as an application does. `dig <name>`
skips `nsswitch.conf` and `/etc/hosts` and sends a DNS query to the server in `resolv.conf` (or to `@<address>`).
When they disagree, the difference tells you which layer to look at.

In a container `/etc/resolv.conf` and `/etc/hosts` are mounted files. Editing them with `vi` works; `sed -i` and `mv`
fail with "Device or resource busy" because they replace the file.

## Task 1: Bring the resolver back

The resolver on dns1 does not answer. Its configuration is `/etc/dnsmasq.d/lab.conf`. Find why, fix it, and start
dnsmasq from that file.

## Task 2: Fix the client path

On c1, `api.lab.internal` must resolve for applications, through the lab resolver (not through `/etc/hosts`). Then
write down what you fixed in `/root/results/m2-dns.txt` on c1:

```text
nameserver=<address of the first nameserver in resolv.conf>
nsswitch_hosts=<sources on the hosts: line, in order>
```

## Task 3: Fix the stale name

`web.lab.internal` still does not lead to web1. Find out who answers for it, and make DNS the only source for it.

Check your work with `mira lab check`; `mira lab hint --check <check-id>` helps with one check.

## What's real vs modelled

| Real | Modelled or limited |
|---|---|
| glibc's name service switch, `/etc/hosts`, `/etc/resolv.conf` | One server both owns the zone and answers clients |
| dnsmasq, DNS over UDP port 53 | No recursion to other servers, no DNSSEC |
| HTTP from `busybox httpd` over veth links | No `systemd-resolved` or other local caching stub |
