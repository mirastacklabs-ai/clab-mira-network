# M8: Working an incident

## The idea

A ticket describes a symptom, not a cause. Work from evidence.

1. **State the symptom precisely.** Which requests, how often, since when? "Always" and "sometimes" point to different
   things.
2. **Reproduce it** with a command you can run again, and time it.
3. **Split the path by layer** and check from the bottom: link, address, route, neighbour, path, transport, name,
   application. Stop at the first layer that is wrong.
4. **Make one hypothesis and one test that could disprove it.** Change one thing, then measure again.
5. **Keep looking.** One fixed problem does not mean the only problem.
6. **Write it down:** symptom, evidence, cause, fix.

An **SLO** (service level objective) is a target such as "90 % of samples are good over 5 minutes". A window keeps old
bad samples until they age out, so wait a full window after a fix before you judge it.

## Tools

The tools of M1 to M7 apply: see the [cheat sheet](../tools.md). To measure intermittent behaviour, repeat and time:

```sh
# alpha
for i in $(seq 20); do
  curl -s -o /dev/null --max-time 3 -w '%{http_code} %{time_total}\n' http://web.example.test/
done
```

Read counters twice and compare the difference. Do not stop or restart a monitor you are measured by: its history
starts again.

## What healthy looks like

- Repeated tests succeed every time, with similar durations.
- Small and large transfers both work.
- Error counters stay flat under normal traffic.

## Further reading

- [Google SRE book: effective troubleshooting](https://sre.google/sre-book/effective-troubleshooting/)
- [Google SRE book: service level objectives](https://sre.google/sre-book/service-level-objectives/)
