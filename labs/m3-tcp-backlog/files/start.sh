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

build_apps() {
	rm -rf /root/m3-src
	cp -r /opt/lab/src /root/m3-src
	make -s -C /root/m3-src install
}

sysctl -qw net.ipv6.conf.all.disable_ipv6=1
sysctl -qw net.ipv6.conf.default.disable_ipv6=1
mkdir -p /root/results /run/m3

case "$node" in
cl)
	data_link eth1
	ip addr replace 10.0.3.1/24 dev eth1
	build_apps
	pgrep -x m3-load >/dev/null || setsid -f /usr/local/bin/m3-load </dev/null >>/var/log/m3-load.log 2>&1
	;;
sv)
	data_link eth1
	ip addr replace 10.0.3.2/24 dev eth1
	sysctl -qw net.core.somaxconn=8
	build_apps
	install -m 755 /opt/lab/m3-ctl /usr/local/bin/m3-ctl
	mkdir -p /etc/m3
	printf 'backlog=1\n' >/etc/m3/srv.conf
	m3-ctl start
	;;
*)
	echo "unknown node $node" >&2
	exit 1
	;;
esac

mkdir -p /run/mira && touch /run/mira/ready
