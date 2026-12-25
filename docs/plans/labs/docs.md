# Brief F9: learner docs

| Field | Value |
|---|---|
| Owns | `docs/guide/` only, plus a "Documentation" section of links in the root `README.md` given to the controller as a diff |
| Branch / worktree | `lab/docs` in `/Users/aarvee/repos/github/public/clab-mira-network-wt/docs` |
| Needs the VM | only for screenshots-free command transcripts, with a VM slot (Global Constraints); optional |

## Rules

As K4 (read the plan's Global Constraints; edit only your paths; stage by name; signed commits with the trailer; no
push; no subagents; blockers to the controller). Read every brief and every lab that exists on `w0-w4` (`git merge
w0-w4` as labs land). Never copy a lab's `solution.md` or `teacher/answers/` content into learner docs: the docs teach
the concepts and tools, the labs hold the faults. `make lint-md` clean.

## Pages (Markdown, plain, linked from `docs/guide/README.md`)

1. `getting-started.md`: what you need (macOS or Linux, Colima profile `mira` or Docker on Linux, `mira` v0.3.0+),
   install `mira`, `mira course add network`, first lab `mira lab start network/m1`, `lab status`, `lab check`,
   `lab hint`, `lab reset`, `lab stop`, the panel (`mira lab panel`).
2. `ai-tutor.md`: connecting the tutor (`mira mcp` with opencode or Claude Code; read core's README for the exact
   config, cite it), what the tutor can and cannot see (results files, not your terminal), how to ask well, hints
   versus answers.
3. `concepts/` one page per module (m1 … m8): the concept, the tools with real command examples on a generic
   topology, what "healthy" looks like, further reading (RFCs, man pages). No lab spoilers.
4. `tools.md`: cheat sheet: `ip` (addr, route, neigh, link, -s, -j), `ss`, `nstat`, `tcpdump`, `tc` (netem),
   `nft`, `conntrack`, `dig`/`getent`, `tracepath`/`ping -M do`, `vtysh`, `iperf3`.
5. `troubleshooting.md`: lab won't start, ready timeout, VM memory, image pull, "checks already pass", reset.
6. `glossary.md` and `real-vs-modelled.md` (course-wide, from concept §3 and each brief).

Done: pages committed on `lab/docs`; reply ≤ 8 lines with the commit and the README diff for the controller.
