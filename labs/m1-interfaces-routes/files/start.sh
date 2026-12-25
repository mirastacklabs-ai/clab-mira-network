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

sysctl -qw net.ipv6.conf.all.disable_ipv6=1
sysctl -qw net.ipv6.conf.default.disable_ipv6=1
mkdir -p /root/results

case "$node" in
h1)
	data_link eth1
	ip addr replace 10.0.1.1/24 dev eth1
	ip route replace 10.0.0.0/16 via 10.0.1.253 dev eth1
	;;
r1)
	data_link eth1
	data_link eth2
	sysctl -qw net.ipv4.ip_forward=1
	ip addr replace 10.0.1.254/24 dev eth1
	;;
h2)
	data_link eth1
	ip addr replace 10.0.2.1/24 dev eth1
	ip route replace 10.0.0.0/16 via 10.0.2.254 dev eth1
	;;
*)
	echo "unknown node $node" >&2
	exit 1
	;;
esac

mkdir -p /run/mira && touch /run/mira/ready
