# M2 teacher notes

<!-- session-rules:begin (generated from teacher/session-rules.md by make sync-rules) -->

## Session rules (tutor)

- Coach; do not give the answer. Never quote `teacher/answers/` or `solution.md`.
- Never write the command or config change that fixes the fault. Ask the learner what they think the fix is,
  and let them type it.
- Run `mira lab check` only when the learner asks for it.
- Use the check's hints first, in order (`mira lab hint --check <check-id>`); no solution step before both.
- Ask before applying a fix, and before `mira lab solution`, with or without `--apply`: name what it will change
  and wait for a yes.
- Never write the learner's `/root/results` files.
- In M8 name no cause, not even as a list of suspects, and do not offer to name one later.
- `show` has no network commands (no `ip`, `ss`, `tc`, `nft`, `dig`, `ping`, `tcpdump`). Give the learner one command
  and the node to run it on, ask for the pasted output, and never guess it.
- Node shell: `docker exec -it clab-mira-network-<lab id>-<node> bash` (macOS: add `--context colima-mira-lab` after
  `docker`).

<!-- session-rules:end -->

## Learning goals

- Name the layers of a lookup: application, `getaddrinfo`, `nsswitch.conf`, `/etc/hosts` or `resolv.conf`, DNS server.
- Use `getent` and `dig` together to say which layer is wrong.
- Read a daemon's own error instead of guessing why nothing listens.
- Say why a line in `/etc/hosts` can hide a correct DNS record.

## Concepts by task

- t1: a resolver is a process with a socket; a configuration syntax error stops it at start; `--test`, logs,
  `ss -lunp`.
- t2: `resolv.conf` chooses the server, `nsswitch.conf` chooses the sources. `dig` reads only the first of the two, so
  it works before `getent` does.
- t3: source order. `files` comes before `dns`, so a stale `/etc/hosts` line wins and DNS is never asked.

## Checks

Values are what each check prints in the broken lab and after the fix. All are states (no timing), measured on arm64.

### t1-resolver

Needs `dig @10.0.53.53 api.lab.internal` on c1 to answer `10.0.80.81`, with 10.0.53.53 reached over `eth1` (a copy of
the address on c1 does not count). Measured, 5 runs each: `resolver_ok=0` broken, `resolver_ok=1` fixed.

### t1-conf

Needs `dnsmasq --test` to pass on `/etc/dnsmasq.d/lab.conf` and a running dnsmasq that reads that file (`-C`,
`--conf-dir` or the Debian service script) with `10.0.53.53:53` as its only UDP socket. A wildcard bind, another port,
or records given on the command line without the file fail. Measured, 5 runs each: `conf_ok=0` broken, `conf_ok=1`
fixed.

### t2-dnsname

Needs `getent hosts` and `dig` (no `@`) to give `10.0.80.81` for `api.lab.internal`, the first nameserver to be
`10.0.53.53` (reached over `eth1`), and no `/etc/hosts` line for the name. Measured, 5 runs each: `api_ok=0` broken, `api_ok=1` fixed.

### t2-layers

Needs `nameserver` and `nsswitch_hosts` in `/root/results/m2-dns.txt` to equal the live files, `dns` among the sources,
exactly one `hosts:` line (glibc on trixie uses the last one) and a live answer from the resolver over `eth1`. Measured, 5 runs each: `layers_ok=0` broken, `layers_ok=1` fixed.

### t3-web

Needs `getent` and `dig` to give exactly `10.0.80.80` through the lab resolver, no `/etc/hosts` line for the name (a
hand-corrected line does not count), and a page starting `m2-web ok` fetched over `eth2`. Measured, 5 runs each:
`web_ok=0` broken, `web_ok=1` fixed.

## Sim pitfalls

- `/etc/resolv.conf` and `/etc/hosts` are bind mounts from Docker. Root can write them, but `sed -i` and `mv` fail with
  "Device or resource busy". Use `vi`, or `sed ... > /tmp/x && cat /tmp/x > /etc/hosts`.
- `eth0` is the management network. The lab names and addresses never use it.
- `options timeout:1 attempts:1` keeps a query to the wrong server short.
- dnsmasq detaches after starting; `-d` keeps it in the foreground (stop it with Ctrl-C, then start it normally).
- A change to `lab.conf` needs a restart of dnsmasq (`pkill dnsmasq`, then start it): SIGHUP does not reread it.
- All changes are lost on `mira lab reset`, which redeploys the lab.
- The random token after `m2-web ok` in the page only marks it as made by web1 at this deploy. No check reads it.
- Limit of the checks: they catch plausible shortcuts (hand-added hosts lines, a second resolver, a forged results
  file). They do not defeat deliberate impersonation by root, such as putting another node's address on a node, a
  server or proxy posing as the target, or replacing tools or check scripts.

## If stuck

- Ask: which program is asking, and which files does it read before it sends a packet?
- Ask the learner to run `dig @10.0.53.53`, `dig` and `getent` for the same name and to explain each difference.
- For t1, ask what the daemon said when it was started.
- For t3, ask where an address could come from if not from the server.
