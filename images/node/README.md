# Node image

`ghcr.io/mirastacklabs-ai/mira-network-node:<course version>` is the one image every lab runs, for linux/amd64 and
linux/arm64. It holds tools only; lab apps are compiled from `labs/<id>/files/src/` when the lab starts. No service
starts by itself: a lab's `start.sh` starts what it needs.

| Package | Gives |
|---|---|
| iproute2 | `ip`, `ss`, `tc`, `nstat` |
| iputils-ping, iputils-tracepath, traceroute, tcpdump | looking at the path and the wire |
| nftables, conntrack, ethtool | `nft`, `conntrack`, `ethtool` |
| bind9-dnsutils, dnsmasq | `dig`, `host`, `nslookup`, a small DNS server |
| frr | `zebra`, `bgpd`, `staticd`, `vtysh` |
| iperf3, curl, socat, netcat-openbsd, busybox | traffic, clients and small servers (`busybox httpd`) |
| procps, psmisc | `ps`, `pgrep`, `killall`, `sysctl` |
| gcc, libc6-dev, make | building the lab apps |
| jq, less, vim-tiny (`vi`), ca-certificates | reading JSON, editing |
| tini | PID 1: reaps orphans |

`tcpdump` drops to the `tcpdump` user before it opens a `-w` file; add `-Z root` to write under `/root`.

## Changing the image

Only the course controller changes the Dockerfile: every lab shares it. Lab authors send the exact change to the
controller instead. After a change run `make image image-smoke`. `smoke.sh` is what `image-smoke` runs.
