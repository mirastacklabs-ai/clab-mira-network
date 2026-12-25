#!/bin/sh
# SPDX-License-Identifier: Apache-2.0
# t3-ping: replies from h2 that crossed leaf, spine and leaf (TTL 61), out of 5.
out=$(ping -c5 -i0.2 -W1 10.0.2.1 2>&1)
echo "$out" >&2
printf 'received=%s' "$(echo "$out" | grep -c ' from 10\.0\.2\.1: .* ttl=61 ')"
