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

# start <name> <log> <cmd...>: run cmd detached unless a process of that name is up
start() {
	name=$1
	log=$2
	shift 2
	pgrep -f "$name" >/dev/null || setsid -f "$@" </dev/null >>"$log" 2>&1
}

sysctl -qw net.ipv6.conf.all.disable_ipv6=1
sysctl -qw net.ipv6.conf.default.disable_ipv6=1
mkdir -p /root/results

case "$node" in
cl)
	cp -r /opt/lab/src /root/m6-src
	make -C /root/m6-src install >/dev/null
	data_link eth1
	ip addr replace 10.0.1.1/24 dev eth1
	ip route replace 10.0.0.0/16 via 10.0.1.254 dev eth1
	mkdir -p /run/m6
	start '^/usr/local/bin/m6-leak' /var/log/m6-leak.log /usr/local/bin/m6-leak
	;;
fw)
	data_link eth1
	data_link eth2
	sysctl -qw net.ipv4.ip_forward=1
	ip addr replace 10.0.1.254/24 dev eth1
	ip addr replace 10.0.2.254/24 dev eth2
	cp /opt/lab/nftables.conf /etc/nftables.conf
	nft -f /etc/nftables.conf
	sysctl -qw net.netfilter.nf_conntrack_udp_timeout=3600
	sysctl -qw net.netfilter.nf_conntrack_udp_timeout_stream=3600
	;;
sv)
	data_link eth1
	ip addr replace 10.0.2.1/24 dev eth1
	ip route replace 10.0.0.0/16 via 10.0.2.254 dev eth1
	mkdir -p /root/www
	echo 'm6-web ok' >/root/www/index.html
	start '^busybox httpd' /var/log/m6-web.log busybox httpd -f -p 8080 -h /root/www
	start '^socat -u UDP-RECV:5140' /var/log/m6-sink.log socat -u UDP-RECV:5140 /dev/null
	start '^socat TCP-LISTEN:2222' /var/log/m6-admin.log socat TCP-LISTEN:2222,fork,reuseaddr SYSTEM:'echo admin'
	;;
*)
	echo "unknown node $node" >&2
	exit 1
	;;
esac

mkdir -p /run/mira && touch /run/mira/ready
