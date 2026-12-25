# SPDX-License-Identifier: Apache-2.0
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
RUN apt-get update && apt-get install -y --no-install-recommends \
      iproute2 iputils-ping iputils-tracepath traceroute tcpdump nftables conntrack ethtool \
      bind9-dnsutils dnsmasq frr iperf3 curl socat netcat-openbsd busybox procps psmisc tini \
      gcc libc6-dev make less vim-tiny ca-certificates jq \
    && rm -rf /var/lib/apt/lists/*
LABEL org.opencontainers.image.source=https://github.com/mirastacklabs-ai/clab-mira-network
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["sleep", "infinity"]
