#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t1-conf: conf_ok=1 when lab.conf passes the syntax test and a running dnsmasq
# that reads it listens on 10.0.53.53:53/udp and on no other udp socket.
conf=/etc/dnsmasq.d/lab.conf
ok=0

# does the process with this pid read $conf?
reads_conf() {
	found=1 main=/etc/dnsmasq.conf prev=
	args=$(tr '\0' '\n' <"/proc/$1/cmdline" 2>/dev/null | tail -n +2)
	for a in $args; do
		opt='' val=''
		case "$prev" in
		-C | --conf-file) opt=file val=$a ;;
		-7 | --conf-dir) opt=dir val=$a ;;
		*)
			case "$a" in
			--conf-file=*) opt=file val=${a#*=} ;;
			--conf-dir=*) opt=dir val=${a#*=} ;;
			-C?*) opt=file val=${a#-C} ;;
			-7?*) opt=dir val=${a#-7} ;;
			esac
			;;
		esac
		prev=$a
		case "$opt" in
		file)
			main=
			[ "$val" = "$conf" ] && found=0
			;;
		dir)
			val=${val%%,*}
			[ "${val%/}" = /etc/dnsmasq.d ] && found=0
			;;
		esac
	done
	# without -C, /etc/dnsmasq.conf is read and may include the directory
	if [ -n "$main" ] && grep -Eq "^[[:space:]]*(conf-dir=/etc/dnsmasq\.d/?(,|[[:space:]]*\$)|conf-file=${conf}[[:space:]]*\$)" "$main"; then
		found=0
	fi
	return "$found"
}

if ! out=$(dnsmasq --test -C "$conf" 2>&1); then
	echo "$out" >&2
else
	for pid in $(pidof dnsmasq); do
		reads_conf "$pid" || {
			echo "pid $pid does not read $conf" >&2
			continue
		}
		socks=$(ss -Hlunp | awk -v p="pid=$pid," 'index($0, p) { sub(/%[^:]*/, "", $4); print $4 }' | sort -u)
		if [ "$socks" = 10.0.53.53:53 ]; then
			ok=1
		else
			echo "pid $pid listens on: ${socks:-nothing}" >&2
		fi
	done
fi
printf 'conf_ok=%s' "$ok"
