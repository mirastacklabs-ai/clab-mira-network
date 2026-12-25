# M2: DNS resolution

## The idea

An application asks `getaddrinfo` for an address. Before any DNS query, the C library reads configuration:

1. `/etc/nsswitch.conf`, line `hosts:`, lists the sources and their order: `files` is `/etc/hosts`, `dns` is a DNS
   server.
2. `/etc/resolv.conf` names the DNS server (`nameserver`) and options such as `timeout` and `rotate`.
3. That server must be running, listening on port 53, and know the answer.

The first source that answers wins. `getent` follows this whole path; `dig` goes straight to a DNS server. When the
two disagree, the difference points to a layer.

## Tools

```sh
# alpha
getent hosts web.example.test                  # what applications get
dig +short web.example.test                    # what the server in resolv.conf says
dig @192.0.2.53 web.example.test               # ask one server directly
grep '^hosts:' /etc/nsswitch.conf
cat /etc/resolv.conf /etc/hosts
# on the DNS server
ss -lunp                                       # who listens on UDP 53
dnsmasq --test -C /etc/dnsmasq.conf            # syntax check only
tcpdump -ni eth1 udp port 53
```

In a container, `/etc/resolv.conf` and `/etc/hosts` are mounted files: edit them in place. `sed -i` and `mv` replace
the file and fail with "Device or resource busy".

## What healthy looks like

- `getent` and `dig` give the same, expected address, quickly.
- One DNS server process listens on the address the clients use.
- `status: NOERROR` in `dig` with an `ANSWER` section. `NXDOMAIN` means the name does not exist; a timeout means
  nothing answered.

## Further reading

- [RFC 1034](https://www.rfc-editor.org/rfc/rfc1034), [RFC 1035](https://www.rfc-editor.org/rfc/rfc1035) (DNS)
- `man 5 nsswitch.conf`, `man 5 resolv.conf`, `man 5 hosts`, `man 3 getaddrinfo`, `man 1 dig`
