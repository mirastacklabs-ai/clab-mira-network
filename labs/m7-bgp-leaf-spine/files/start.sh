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

# data links are IPv4 only
data_link() {
	wait_link "$1"
	sysctl -qw "net.ipv6.conf.$1.disable_ipv6=1"
	ip link set "$1" up
}

addr() {
	data_link "$1"
	ip addr replace "$2" dev "$1"
}

# loopback address, forwarding and FRR with this node's config
router() {
	sysctl -qw net.ipv4.ip_forward=1
	ip link set lo up
	ip addr replace "$1" dev lo
	cp /opt/frr/frr.conf /etc/frr/frr.conf
	chown frr:frr /etc/frr/frr.conf
	sed -i 's/^bgpd=.*/bgpd=yes/' /etc/frr/daemons
	mkdir -p /var/log/frr
	chown frr:frr /var/log/frr
	/usr/lib/frr/frrinit.sh start </dev/null >>/var/log/frr/start.log 2>&1
}

host() {
	addr eth1 "$1"
	ip route replace 10.0.0.0/16 via "$2" dev eth1
	ip route replace 10.254.0.0/16 via "$2" dev eth1
}

sysctl -qw net.ipv6.conf.all.disable_ipv6=1
sysctl -qw net.ipv6.conf.default.disable_ipv6=1
mkdir -p /root/results

case "$node" in
spine1)
	addr eth1 10.255.1.1/31
	addr eth2 10.255.3.1/31
	sysctl -qw net.ipv4.icmp_ratelimit=0
	router 10.254.0.1/32
	;;
spine2)
	addr eth1 10.255.2.1/31
	addr eth2 10.255.4.1/31
	sysctl -qw net.ipv4.icmp_ratelimit=0
	router 10.254.0.2/32
	;;
leaf1)
	addr eth1 10.0.1.254/24
	addr eth3 10.255.1.0/31
	addr eth4 10.255.2.0/31
	# equal-cost paths are chosen per flow (addresses and ports)
	sysctl -qw net.ipv4.fib_multipath_hash_policy=1
	router 10.254.0.11/32
	;;
leaf2)
	addr eth1 10.0.2.254/24
	addr eth3 10.255.3.0/31
	addr eth4 10.255.4.0/31
	sysctl -qw net.ipv4.fib_multipath_hash_policy=1
	router 10.254.0.12/32
	;;
h1)
	host 10.0.1.1/24 10.0.1.254
	;;
h2)
	sysctl -qw net.ipv4.icmp_ratelimit=0
	host 10.0.2.1/24 10.0.2.254
	;;
*)
	echo "unknown node $node" >&2
	exit 1
	;;
esac

mkdir -p /run/mira && touch /run/mira/ready
