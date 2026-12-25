#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Deploy-time setup, one case per node: sh start.sh <node>.
set -eu

node=$1

wait_link() {
	for _ in $(seq 1 30); do
		ip link show "$1" >/dev/null 2>&1 && return 0
		sleep 1
	done
	echo "no $1" >&2
	return 1
}

# data links are IPv4 only, and every frame on them is one segment
data_link() {
	wait_link "$1"
	sysctl -qw "net.ipv6.conf.$1.disable_ipv6=1"
	ethtool -K "$1" tso off gso off gro off
	ip link set "$1" up
}

sysctl -qw net.ipv6.conf.all.disable_ipv6=1
sysctl -qw net.ipv6.conf.default.disable_ipv6=1
mkdir -p /root/results

# the state of this node's filters and TCP receive settings before the learner starts
save_start() {
	mkdir -p /run/mira
	nft -s list ruleset >/run/mira/nft.start
	cat /proc/net/ip_tables_names >/run/mira/iptables.start 2>/dev/null || : >/run/mira/iptables.start
	sysctl net.ipv4.tcp_rmem net.ipv4.tcp_window_scaling net.ipv4.tcp_moderate_rcvbuf >/run/mira/tcp.start
}

case "$node" in
c1)
	data_link eth1
	ip addr replace 10.0.1.1/24 dev eth1
	ip route replace 10.0.0.0/16 via 10.0.1.254 dev eth1 advmss 1460
	# resolv.conf is a bind mount: write in place, never rename over it
	printf 'nameserver 10.0.53.53\nnameserver 10.0.53.35\noptions rotate timeout:2 attempts:1\n' >/etc/resolv.conf
	sed 's/^hosts:.*/hosts:          files dns/' /etc/nsswitch.conf >/tmp/nsswitch.new
	cat /tmp/nsswitch.new >/etc/nsswitch.conf
	save_start
	mkdir -p /run/m8
	pgrep -f '^sh /opt/lab/m8-slo.sh' >/dev/null ||
		setsid -f sh /opt/lab/m8-slo.sh </dev/null >>/var/log/m8-slo.log 2>&1
	;;
r1)
	data_link eth1
	data_link eth2
	data_link eth3
	sysctl -qw net.ipv4.ip_forward=1
	ip addr replace 10.0.1.254/24 dev eth1
	ip link set eth2 mtu 1400
	ip addr replace 10.255.0.0/31 dev eth2
	ip addr replace 10.0.53.254/24 dev eth3
	ip route replace 10.0.2.0/24 via 10.255.0.1 dev eth2
	;;
r2)
	data_link eth1
	data_link eth2
	sysctl -qw net.ipv4.ip_forward=1
	ip link set eth1 mtu 1400
	ip addr replace 10.255.0.1/31 dev eth1
	ip addr replace 10.0.2.254/24 dev eth2
	ip route replace 10.0.1.0/24 via 10.255.0.0 dev eth1
	ip route replace 10.0.53.0/24 via 10.255.0.0 dev eth1
	cp /opt/lab/nftables.conf /etc/nftables.conf
	nft -f /etc/nftables.conf
	tc qdisc replace dev eth1 root netem loss 3%
	;;
dns1)
	data_link eth1
	ip addr replace 10.0.53.53/24 dev eth1
	ip route replace 10.0.0.0/16 via 10.0.53.254 dev eth1
	mkdir -p /etc/dnsmasq.d
	cp /opt/lab/lab.conf /etc/dnsmasq.d/lab.conf
	ss -Hlun | grep -q '10\.0\.53\.53:53 ' ||
		dnsmasq -C /etc/dnsmasq.d/lab.conf </dev/null >>/var/log/dnsmasq.log 2>&1
	;;
web1)
	data_link eth1
	ip addr replace 10.0.2.10/24 dev eth1
	ip route replace 10.0.0.0/16 via 10.0.2.254 dev eth1
	save_start
	mkdir -p /srv/www
	echo ok >/srv/www/health
	[ -f /srv/www/blob.bin ] || head -c 262144 /dev/urandom >/srv/www/blob.bin
	(cd /srv/www && sha256sum blob.bin >blob.sha256)
	pgrep -f 'httpd -f -p 8080' >/dev/null ||
		setsid -f busybox httpd -f -p 8080 -h /srv/www </dev/null >>/var/log/httpd.log 2>&1
	;;
*)
	echo "unknown node $node" >&2
	exit 1
	;;
esac

mkdir -p /run/mira && touch /run/mira/ready
