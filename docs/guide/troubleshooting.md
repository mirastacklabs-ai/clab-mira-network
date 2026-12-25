# Troubleshooting

## The lab will not start

- `mira doctor` shows what your machine or VM lacks.
- "lab ... is already active": only one lab runs per docker context. Run `mira lab stop` first.
- "a containerlab lab named ... already exists": containers are left from an earlier run. List them with
  `docker --context <context> ps -a --filter label=containerlab` and remove the ones named `clab-mira-network-*`.
- Docker errors on macOS: is the VM running (`mira vm status`)? Does `docker context ls` show the context you expect?
  `MIRA_DOCKER_CONTEXT` or `--context` overrides it.
- `MIRA_LAB_HOME`, if you set it, must be an absolute path under your home directory on macOS.

## "lab not ready after ..."

Start waits until the lab has reached its starting state. The message names the node and the probe that keeps failing.
The containers stay, so you can look at them, or run `mira lab reset` or `mira lab stop`. A busy or small VM is a
common reason: stop other workloads and try again. If it repeats, report the message.

## The VM is short of memory

Labs are small, but the VM has to hold every node. Symptoms are processes being killed and slow or failing starts.
`mira vm up` creates a VM with 8 GiB. Stop other labs and other containers that run in it.

## The image will not pull

The first start downloads `ghcr.io/mirastacklabs-ai/mira-network-node:<course version>` (linux/amd64 and
linux/arm64). Check your network and proxy, and try `docker --context <context> pull` with that name to see the
error. A stale login to `ghcr.io` can refuse a public image: `docker logout ghcr.io`.

## The checks already pass

You are probably on a lab you already solved: `mira lab status` shows which is active, and `mira lab reset` returns it
to the start. (Course developers see "every check already passes before the solution" from `lab verify`: that is a
bug in the lab.)

## A check fails although it looks fixed

- Read the check's description and `mira lab hint --check <check-id>`.
- A value of `NA` means data is missing, for example traffic that is not running or a results file not yet written.
- Results files are plain `key=value` lines on the node the task names.
- Checks read live state, so a results file alone does not pass.
- Some fixes need a moment to show in counters; run the check again.

## Opening a shell on a node

Use `docker exec -it clab-mira-network-<lab id>-<node> bash`; on macOS add `--context colima-mira-lab` after
`docker`. See [Getting started](getting-started.md#5-open-a-shell-on-a-node).

## Start over

`mira lab reset` redeploys the lab. Every change and results file is lost; recorded progress stays.
`mira course redo <task>` rewinds to the start of one task.
