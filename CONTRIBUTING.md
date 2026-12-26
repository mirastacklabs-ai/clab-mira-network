# Contributing

The plan and the lab briefs are in `docs/plans/`. The lab contract in the plan binds every lab;
`labs/m1-interfaces-routes` is the reference to copy.

## Rules

- Tools run in containers; install nothing on the host. `make dev-mira` downloads `mira` into the gitignored `.dev/`.
- Labs run on the course's own VM: Colima profile `mira-network`, docker context `colima-mira-network` (4 CPUs,
  4 GiB). Lint and image builds use `colima`. Don't change another course's Colima profile.
- At most 2 labs run at once on that VM, and never two of the timing labs (m3, m4, m6, m8): take a slot, below.
- Stage files by name and sign off commits (`git commit -s`).
- An author edits only `labs/<their lab>/` (the instructor kit: `teacher/`). Shared files (`images/`, `Makefile`,
  `course.yaml`, `.github/`, root docs) change through the course controller.
- `make lint` must be clean. `make help` lists the targets.

## Dev loop

```sh
# controller, once per Dockerfile change:
make image image-smoke

# author, in their own worktree:
git -C /Users/aarvee/repos/github/public/clab-mira-network worktree add \
  /Users/aarvee/repos/github/public/clab-mira-network-wt/<lab> -b lab/<lab> w0-w4
cd /Users/aarvee/repos/github/public/clab-mira-network-wt/<lab>
make dev-mira                                  # download to .dev/, not an install
export MIRA_LAB_HOME="$PWD/.dev/home" MIRA_DOCKER_CONTEXT=colima-mira-network
.dev/mira course add ./                        # again after every edit, with the lab stopped

# take a VM slot
S=/Users/aarvee/repos/github/public/clab-mira-network/.dev/vm-slots; mkdir -p "$S"
slot=; n=0
while [ -z "$slot" ]; do
  if mkdir "$S/slot-1" 2>/dev/null; then slot="$S/slot-1"
  elif mkdir "$S/slot-2" 2>/dev/null; then slot="$S/slot-2"
  else n=$((n + 1)); [ "$n" -le 60 ] || { echo BLOCKED; break; }; sleep 20
  fi
done
echo <lab> > "$slot/owner"

.dev/mira lab start network/<alias>
.dev/mira lab check                            # must fail
.dev/mira lab solution --apply --yes
.dev/mira lab check                            # must pass
.dev/mira lab stop
.dev/mira lab verify network/<alias> --verbose > .dev/verify.log 2>&1   # one waiter on this log

# release the slot
rm "$slot/owner" && rmdir "$slot"
```

Never pass `--name` to `mira lab start`: the default name keeps containers unique per lab.

## What checks defend against

Learners are root in privileged nodes, so checks have a stated limit (plan D19).

- In scope, and checks must defeat them: a forged results file, a stopped or slowed generator, allow-all or flushed
  firewalls, static or policy routes standing in for the protocol, routing around the faulty element (also over the
  `eth0` management network), host-side workarounds (MTU, route `mtu` or `advmss`, `tcp_mtu_probing`, sysctls),
  removing a security control on both ends, and changed thresholds.
- Out of scope: deliberate impersonation by root, such as another node's address on a node, a proxy or server posing
  as the target, `LD_PRELOAD`, `tc pedit` rewrites, bind mounts over `/opt/lab` or replaced tools.
  [mira-lab-core issue #13](https://github.com/mirastacklabs-ai/mira-lab-core/issues/13) tracks this limit.

Each lab's `teacher.md` states the limit under Sim pitfalls.

## Things that bite

- `expect.regex` sees the raw stdout. A trailing newline defeats `$`, so print values with `printf 'key=%s' "$v"`,
  not `echo`.
- Only a solution step's stdout is kept in an error: print diagnostics there on failure.
- Files are installed without the exec bit: run scripts as `sh /opt/lab/x.sh`, or `install -m 755` them in
  `start.sh`.
- Every topology sets `topology.defaults.kind: linux` and every `lab.yaml` sets `telemetry: false`. The image, the
  pull policy and the bind go under `topology.defaults` too.
- Every link sets `mtu: 1500`; `eth0` is management and never part of a lab path.
- `tcpdump` drops privileges before it opens a `-w` file: add `-Z root` to write under `/root`.
- A lab with C apps copies `files/src/Makefile` byte for byte from clab-mira-compute's
  `labs/m1-process-lifecycle` (read-only); `make lint` checks that all copies here are identical.
