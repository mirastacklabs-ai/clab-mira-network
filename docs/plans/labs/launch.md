# Brief F10: launch kit `~/mira-network-launch`

| Field | Value |
|---|---|
| Owns | `/Users/aarvee/mira-network-launch/` (new local git repo, no remote) |
| Model to copy (read-only) | `/Users/aarvee/mira-rdma-launch/`: **`plans/TEAM.md` and `plans/COURSE-VIDEOS.md` (the four-course method; where they differ from the rest, they win)**, `CLAUDE.md`, `plans/README.md`, `plans/TEMPLATE.md`, `plans/compute/` (compute's plans: same shape for network), `posts/m9.md` |
| Needs the VM | no (rehearsals happen in the recording step, not here) |

## Rules

- `~/mira-rdma-launch` is read-only: never edit, commit or run its scripts from here. Its `video-kit/` tools are reused
  later by path; this kit writes plans and copy only.
- Install nothing. No uploads, no posts, no logins: files only. No user name or email in any file.
- Plain local git: `git init`, stage by name, commit. Never spawn subagents. Blockers to the controller.

## Files

- `CLAUDE.md`: adapted from the rdma one for the network course (repo `clab-mira-network`, course `network`, spoken
  "C-lab Meera network", "Meera" in voice text, "Linux networking on a laptop" wherever a number appears, no vendor
  names, publishing needs the user's go-ahead). Channels as the rdma file (same accounts); playlist name for this
  series: "Linux and Data-Centre Networking: learn on your laptop" (new playlist, created by the user).
- `plans/README.md`: the rdma runbook adapted (same lock, tools by path to `~/mira-rdma-launch/video-kit`, tutor =
  opencode on `mira mcp` with the released `mira` v0.3.0+ and `mira course add network`, lab VM context
  `colima-mira`, record only when `docker --context colima-mira ps` shows no lab containers).
- `plans/net1-*.md` … `plans/net8-*.md` (work folders and lock owners `net1..net8`, `MIRA_LOCK_PRIO=30`) from `TEMPLATE.md`, one per lab, from the lab's `README.md`, `solution.md`,
  `teacher.md` on `w0-w4` (`/Users/aarvee/repos/github/public/clab-mira-network`, read-only) and its brief: learner
  script per task with the real node names (`mira lab shell <node>` / container `clab-mira-network-<lab>-<node>`),
  a wrong guess per task, panel moments, narration draft, honesty section, three shorts, YouTube package, LinkedIn.
- `plans/00-series.md`: series order and an episode-0 "why Linux networking" short explainer outline.
- `posts/series-launch.md`: launch copy for YouTube, LinkedIn (company + personal) and Instagram.

Done: committed; reply ≤ 8 lines with the file list and anything a lab must change to record well.
