# M3: TCP handshake and accept queue

## The idea

TCP opens a connection with SYN, SYN-ACK, ACK. The kernel does this on its own and places the finished connection in
the listener's **accept queue** until the program calls `accept()`. The queue's limit is the smaller of the `backlog`
the program passed to `listen()` and the sysctl `net.core.somaxconn`.

If connections arrive faster than the program accepts them, the queue fills. The kernel then drops handshake packets
and counts them. The program sees nothing. A client retransmits, typically after about 1 second, so the symptom is
slow connections rather than clean errors.

## Tools

```sh
# beta (the server)
ss -ltn                                   # Recv-Q: waiting now; Send-Q: the limit
nstat -az | grep -i listen                # TcpExtListenOverflows, TcpExtListenDrops
sysctl net.core.somaxconn
tcpdump -ni eth1 'tcp[tcpflags] & tcp-syn != 0'   # SYN and SYN-ACK only
# alpha (a client)
ss -tan                                   # states: SYN-SENT, ESTAB, ...
curl -o /dev/null -w '%{time_connect}\n' http://web.example.test/
```

`nstat` without `-a` shows only the change since your last call.

## What healthy looks like

- `Recv-Q` on a listener stays near 0 and well below `Send-Q`.
- The listen counters do not grow under load. Compare two readings a few seconds apart.
- Connect times stay in milliseconds, with no steps of about 1 second.

A large queue absorbs bursts. It does not help a server that is too slow on average.

## Further reading

- [RFC 9293](https://www.rfc-editor.org/rfc/rfc9293) (TCP)
- `man 2 listen`, `man 8 ss`, `man 8 nstat`,
  [kernel IP sysctls](https://docs.kernel.org/networking/ip-sysctl.html)
