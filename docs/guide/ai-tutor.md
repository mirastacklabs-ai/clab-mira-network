# AI tutor

`mira mcp` lets an assistant you already use act as a lab instructor. The course brings no AI. `mira mcp` is a stdio
[MCP](https://modelcontextprotocol.io) server built into `mira`: it gives the assistant your progress, the lab's
task sheet, checks, hints and the course's teaching notes. See the core
[command reference](https://github.com/mirastacklabs-ai/mira-lab-core/blob/v0.3.0/docs/reference/cli.md#mira-mcp).

## Connect it

**Claude Code** (this command comes from `mira mcp --help`):

```sh
claude mcp add mira -- mira mcp --course network
```

**opencode**: put this in `opencode.json` in an empty directory and run `opencode` there. The format is described in
the [opencode MCP documentation](https://opencode.ai/docs/mcp-servers/).

```json
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "mira": {
      "type": "local",
      "command": ["mira", "mcp", "--course", "network"],
      "enabled": true
    }
  }
}
```

Neither harness has been tested with this course yet. If you use your own `MIRA_LAB_HOME` or docker context, set
`MIRA_LAB_HOME` and `MIRA_DOCKER_CONTEXT` in the server's environment too.

Then ask: "Start my Mira course" or "I'm stuck on this check".

## What the tutor can and cannot see

| It can | It cannot |
|---|---|
| Read the course map, lab status, task sheets and teaching notes | See your terminal or your shell history |
| Run the checks and reveal hints | Run `ip`, `ss`, `tc`, `nft`, `conntrack`, `vtysh`, `dig` or `tcpdump` to look |
| Read the files under `/root/results/` on a node | Read other files or counters on a node |

The missing network commands are
[core issue #8](https://github.com/mirastacklabs-ai/mira-lab-core/issues/8). When the tutor needs network state, run
the command yourself on the node and paste the output. If it states something it could not have seen, ask how it
knows. This course has no metrics to query.

## Demonstrations

The tutor can also **change** the lab: run a command, or apply the solution of a task. It should do so only when you
ask, and it should say what will change first. The task is then recorded as assisted. These commands run as root inside
privileged containers on the lab VM, which can reach your home directory on macOS, so approve each call and do not
"always allow" them. opencode by default runs MCP tools without asking.

## How to ask well

- Say what you did, what you expected and what you saw. Paste the output.
- Name the node and the check: "`t1-...` on `h1` fails".
- Predict before you run: "I expect the counter to go up".
- Ask "why" after a fix works, and explain it back in one sentence.

## Hints versus answers

Hints come in steps, two for each check, and the second stops short of the answer. The tutor shares them one at a
time. If you insist on the full answer, it records all hints of the check as used before it tells you. Only a check can
mark work as passed, and the tutor can be wrong: trust the checks and the lab's "What's real vs modelled" section.

The tutor, and its model provider, see what you type and what the tools return. Read their privacy terms, and do not
paste secrets.
