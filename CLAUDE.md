# clab-mira-network

The Linux & DC Networking course (labs m1–m8) for mira-lab-core. Plan: `docs/plans/2026-12-26-network-w0-w4.md`.
Lab briefs: `docs/plans/labs/mN.md`. Instructor kit: `teacher/`. Reference course: clab-mira-compute (read-only).

## Execution standard: parallel by default (owner's rule)

- Go all in with async, parallel execution through subagents. Never run independent work one item at a time.
- Dispatch every independent task in the same turn: authors, reviewers, the answer-key sync and CI. Start a review
  the moment a branch is pushed, while CI runs.
- Timing-sensitive lab runs (m3 backlog, m4 retransmits, m6 table growth, m8 SLO) can't share one VM in parallel.
  Measure their thresholds as ONE parallel GitHub Actions matrix on separate runners (a temporary probe branch with
  a draft PR, deleted afterwards), not as back-to-back runs on the local VM.
- When investigating a flake, run enough copies at once to catch it in a single round, and make the failure path print
  its diagnosis to stdout first. Core keeps only a step's stdout in its error.
- The orchestrator only waits on work that is actually running.

## Course rules

- Core floor: `core: ">=0.2.0"`. `course.yaml` uses only v0.2.0 fields plus `version`. Labs set `telemetry: false` and
  `topology.defaults.kind: linux`, and run scripts as `sh /opt/lab/x.sh` (installed files lose their exec bits).
- Node image: `ghcr.io/mirastacklabs-ai/mira-network-node:<version>` (debian:trixie-slim, tini, FRR, nftables,
  tcpdump, dnsmasq), pinned in every topology. Fault apps compile at lab start, not at image build.
- `expect.regex` sees raw stdout, so print values with `printf 'key=%s'` and no newline.
- Every check needs live process or state evidence (a packet, a counter, a socket, a route). A hand-written answer
  file alone must fail.
- Thresholds follow plan §5: threshold ≥ 1.5 × worst fixed value and ≤ 0.5 × best broken value, measured over at least
  5 broken and 5 fixed runs on both architectures. Prefer counters (nstat, `ss -ti`, nft counters, conntrack -C)
  and per-interval values over sliding percentiles: one VM stall must not flip a check.
- Never write a VM-wide sysctl (`nf_conntrack_max`, `nf_conntrack_buckets` are global). Only per-netns `net.*` keys.
- No lab pins a CPU; traffic generators are rate-limited. The last hint stops one step before the answer. Source
  comments stay neutral (SPDX only).

## Commands (containers only; install nothing on the host)

- `make lint` runs all checks; `make dev-mira` downloads core v0.2.0 into `.dev/mira` (checksum verified).
- After every lab edit: `.dev/mira course add ./`, or verify tests the old installed copy.
- `MIRA_LAB_HOME` must be under `$HOME` (Colima mounts only `$HOME`); use `.dev/<name>-home`, never `~/.mira-lab`.
- Labs run on the course's own VM: Colima profile `mira-network`, context `--context colima-mira-network` (4 CPUs,
  4 GiB; created with `--activate=false`). At most 2 labs at once, never two timing labs (m3, m4, m6, m8), via the
  slot locks in `.dev/vm-slots/`. Stop the VM when no work is running. Never touch another course's Colima profile.
- Verify: `.dev/mira lab verify <lab-id> --course network --context colima-mira-network --verbose`; `--all` for the gate.
- CI: lint, then the image on amd64 and arm64, then a replay of every lab on ubuntu-24.04 and ubuntu-24.04-arm.
- `lab verify` names its containers `mira-verify-*` (`lab start` uses `clab-mira-network-<lab>-<node>`) and hides
  solution stdout when the lab passes. CI steps run under `bash -e`: background samplers need `set +e`.

## Workflow

- Opus plans and reviews (qa-reviewer, read-only, P0–P3); Sonnet implements. One git worktree per lab branch.
- Merge lab branches into `w0-w4`; the PR goes to main. Squash-merge and tag only after CI is green.
- Never touch clab-mira-rdma, clab-mira-compute, the other course repos, `~/.mira`, `~/.mira-lab`, or other
  sessions' containers. mira-lab-core is read-only: core bugs become issues there, never PRs or tags.
- Stage files by name. Secrets go only in a gitignored `.env.local`.
