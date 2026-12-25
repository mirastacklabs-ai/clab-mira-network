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
c1)
	data_link eth1
	data_link eth2
	ip addr replace 10.0.53.1/24 dev eth1
	ip addr replace 10.0.80.1/24 dev eth2
	# resolv.conf and hosts are bind mounts: write in place, never rename over them
	printf 'nameserver 10.0.53.35\noptions timeout:1 attempts:1\n' >/etc/resolv.conf
	sed -i 's/^hosts:.*/hosts:          files/' /etc/nsswitch.conf
	grep -q '^10\.0\.80\.99[[:space:]]' /etc/hosts || printf '10.0.80.99\tweb.lab.internal\n' >>/etc/hosts
	;;
dns1)
	data_link eth1
	ip addr replace 10.0.53.53/24 dev eth1
	mkdir -p /etc/dnsmasq.d
	cp /opt/lab/lab.conf /etc/dnsmasq.d/lab.conf
	# the error, if any, stays in the log
	dnsmasq -C /etc/dnsmasq.d/lab.conf </dev/null >>/var/log/dnsmasq.log 2>&1 || true
	;;
web1)
	data_link eth1
	ip addr replace 10.0.80.80/24 dev eth1
	ip addr replace 10.0.80.81/24 dev eth1
	mkdir -p /srv/www
	printf 'm2-web ok %s\n' "$(od -An -N8 -tx1 /dev/urandom | tr -d ' \n')" >/srv/www/index.html
	for addr in 10.0.80.80 10.0.80.81; do
		ss -Hltn "src $addr:8080" | grep -q . ||
			busybox httpd -p "$addr:8080" -h /srv/www </dev/null >>/var/log/httpd.log 2>&1
	done
	;;
*)
	echo "unknown node $node" >&2
	exit 1
	;;
esac

mkdir -p /run/mira && touch /run/mira/ready
