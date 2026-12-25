# M2 solution

Open a node with `docker exec -it clab-mira-network-m2-dns-<node> bash`
(macOS: see the README).

## Task 1: Bring the resolver back

On dns1:

```sh
ss -lunp                                        # nothing on port 53
tail /var/log/dnsmasq.log                       # bad option at line 7 of /etc/dnsmasq.d/lab.conf
sed -i 's/^adress=/address=/' /etc/dnsmasq.d/lab.conf
dnsmasq --test -C /etc/dnsmasq.d/lab.conf       # syntax check OK.
dnsmasq -C /etc/dnsmasq.d/lab.conf
ss -lunp                                        # 10.0.53.53:53
```

## Task 2: Fix the client path

On c1:

```sh
dig api.lab.internal                  # times out
cat /etc/resolv.conf                  # 10.0.53.35, digits swapped
printf 'nameserver 10.0.53.53\noptions timeout:1 attempts:1\n' > /etc/resolv.conf
dig +short api.lab.internal           # 10.0.80.81
getent hosts api.lab.internal         # still nothing
grep hosts /etc/nsswitch.conf         # hosts: files
sed -i 's/^hosts:.*/hosts: files dns/' /etc/nsswitch.conf
getent hosts api.lab.internal         # 10.0.80.81
printf 'nameserver=10.0.53.53\nnsswitch_hosts=files dns\n' > /root/results/m2-dns.txt
```

## Task 3: Fix the stale name

On c1:

```sh
getent hosts web.lab.internal         # 10.0.80.99
dig +short web.lab.internal           # 10.0.80.80
grep web /etc/hosts                   # a stale line, read before DNS
sed '/web\.lab\.internal/d' /etc/hosts > /tmp/hosts && cat /tmp/hosts > /etc/hosts
curl http://web.lab.internal:8080/    # m2-web ok ...
```

`sed -i` does not work on `/etc/hosts` here: it is a mounted file.

## Apply it all

```sh
mira lab solution --apply
```
