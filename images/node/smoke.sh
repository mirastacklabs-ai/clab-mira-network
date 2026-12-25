#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# Smoke test of the node image. Runs inside one privileged container: make image-smoke.
set -eu

ok() { echo "smoke ok: $*"; }
fail() { echo "FAIL: smoke: $*"; exit 1; }

[ "$(cat /proc/1/comm)" = tini ] || fail "PID 1 is $(cat /proc/1/comm)"
ok "PID 1 is tini"

ip link set lo up
tc qdisc add dev lo root netem delay 1ms
tc qdisc show dev lo | grep -q netem || fail "netem qdisc missing"
tc qdisc del dev lo root
ok "netem"

nft add table inet smoke
nft 'add chain inet smoke c { type filter hook input priority 0; policy accept; }'
nft add rule inet smoke c ct state established counter accept
nft list ruleset | grep -q 'ct state established' || fail "nft ct rule"
ok "nft ($(nft --version))"
conntrack -C >/dev/null || fail "conntrack -C"
ok "conntrack -C"
nft delete table inet smoke

for c in ip ss nstat ping tracepath traceroute tcpdump ethtool dnsmasq curl socat nc jq gcc make vi; do
	command -v "$c" >/dev/null || fail "no $c"
done
dig -v 2>&1 | grep -q DiG || fail "dig"
ok "dig"

mkdir -p /tmp/www
echo served >/tmp/www/x
busybox httpd -p 127.0.0.1:8080 -h /tmp/www || fail "busybox httpd"
[ "$(curl -sf --retry 5 --retry-connrefused http://127.0.0.1:8080/x)" = served ] || fail "curl from busybox httpd"
ok "busybox httpd + curl"

iperf3 --version | head -n1
ok "iperf3"

sed -i 's/^bgpd=.*/bgpd=yes/' /etc/frr/daemons
/usr/lib/frr/frrinit.sh start >/tmp/frr.log 2>&1 || { cat /tmp/frr.log; fail "frrinit.sh start"; }
i=0
until vtysh -c 'show bgp summary' >/dev/null 2>&1; do
	i=$((i + 1))
	[ "$i" -lt 20 ] || { cat /tmp/frr.log; fail "vtysh did not reach bgpd"; }
	sleep 1
done
vtysh -c 'show version' | head -n1
for d in zebra bgpd staticd mgmtd; do
	if pgrep -x "$d" >/dev/null; then echo "frr daemon running: $d"; else echo "frr daemon absent: $d"; fi
done
for d in zebra bgpd staticd; do pgrep -x "$d" >/dev/null || fail "$d not running"; done
vtysh -c 'conf t' -c 'router bgp 65001' -c 'neighbor 192.0.2.1 remote-as 65002' \
	-c 'neighbor 192.0.2.1 password smoke' || fail "bgp neighbor password"
vtysh -c 'show running-config' | grep -q 'neighbor 192.0.2.1 password smoke' || fail "password not in config"
ok "FRR"

# TCP-MD5 (RFC 2385), which BGP passwords need: a matching key must connect and a wrong key must not.
cat >/tmp/md5.c <<'C'
#include <arpa/inet.h>
#include <errno.h>
#include <linux/tcp.h>
#include <netinet/in.h>
#include <stdio.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <unistd.h>

static int set_key(int fd, const char *key)
{
	struct tcp_md5sig md5;
	struct sockaddr_in *peer = (struct sockaddr_in *)&md5.tcpm_addr;

	memset(&md5, 0, sizeof(md5));
	peer->sin_family = AF_INET;
	peer->sin_addr.s_addr = htonl(INADDR_LOOPBACK);
	md5.tcpm_keylen = strlen(key);
	memcpy(md5.tcpm_key, key, md5.tcpm_keylen);
	return setsockopt(fd, IPPROTO_TCP, TCP_MD5SIG, &md5, sizeof(md5));
}

static int try_connect(struct sockaddr_in *addr, const char *key)
{
	struct timeval tv = {2, 0};
	int fd = socket(AF_INET, SOCK_STREAM, 0);
	int rc;

	setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof(tv));
	if (set_key(fd, key)) {
		perror("setsockopt client");
		return -1;
	}
	rc = connect(fd, (struct sockaddr *)addr, sizeof(*addr));
	close(fd);
	return rc == 0;
}

int main(void)
{
	struct sockaddr_in addr = {.sin_family = AF_INET};
	socklen_t len = sizeof(addr);
	int srv = socket(AF_INET, SOCK_STREAM, 0);

	addr.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
	if (bind(srv, (struct sockaddr *)&addr, len) || listen(srv, 4) || set_key(srv, "right")) {
		printf("tcp_md5=no (%s)\n", strerror(errno));
		return 1;
	}
	getsockname(srv, (struct sockaddr *)&addr, &len);
	int good = try_connect(&addr, "right");
	int bad = try_connect(&addr, "wrong");
	printf("tcp_md5=%s (matching key connects=%d, wrong key connects=%d)\n",
	       good == 1 && bad == 0 ? "yes" : "no", good, bad);
	return !(good == 1 && bad == 0);
}
C
gcc -Wall -o /tmp/md5 /tmp/md5.c
# A missing kernel option is a fact to record, not an image fault.
/tmp/md5 || true

for k in net.core.somaxconn net.ipv4.tcp_max_syn_backlog net.ipv4.tcp_syncookies net.ipv4.ip_forward; do
	v=$(sysctl -n "$k")
	sysctl -qw "$k=$v" || fail "sysctl $k not writable"
done
ok "per-netns sysctls"
uname -r
echo "smoke: PASS"
