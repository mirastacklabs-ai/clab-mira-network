# Getting started

## What you need

- macOS with [Colima](https://github.com/abiosoft/colima) and the Docker CLI, or Linux with a Docker engine.
- [`mira`](https://github.com/mirastacklabs-ai/mira-lab-core) **v0.3.0 or later**.
- Network access on the first run, to download the course and the node image.
- Comfort with a Linux shell. The course lists `compute` as recommended earlier study.

`mira doctor` checks whether your machine can run labs.

## 1. Install `mira`

Releases carry `linux_amd64`, `linux_arm64` and `darwin_arm64` archives. This example is for macOS on Apple Silicon;
set `os` and `arch` for your machine.

```sh
v=0.3.0 os=darwin arch=arm64
base=https://github.com/mirastacklabs-ai/mira-lab-core/releases/download/v$v
curl -fLO "$base/mira_${v}_${os}_${arch}.tar.gz"
curl -fLO "$base/checksums.txt"
shasum -a 256 --ignore-missing -c checksums.txt   # Linux: sha256sum --ignore-missing -c checksums.txt
tar -xzf "mira_${v}_${os}_${arch}.tar.gz" mira
```

Put `mira` on your `PATH`. The [core README](https://github.com/mirastacklabs-ai/mira-lab-core#install) also shows
how to verify the signature of the checksums with `cosign`.

## 2. The lab VM (macOS)

```sh
mira vm up
```

This creates or starts a Colima profile named `mira-lab` (docker context `colima-mira-lab`), which `mira` then uses by
default. If you already run a Colima profile named `mira`, you can skip this step: without `colima-mira-lab`, `mira`
uses the context `colima-mira`. To choose one yourself, set `MIRA_DOCKER_CONTEXT`. On Linux, skip this step.

## 3. Add the course

```sh
mira course add network
mira lab list
```

## 4. Run the first lab

```sh
mira lab start network/m1     # deploys containers and waits until the lab is ready
mira lab status               # the lab, its containers and the path of the task sheet
mira lab check                # runs the checks; they fail until you fix the lab
```

Read the task sheet (the lab's `README.md`; `lab status` prints where it is).

## 5. Open a shell on a node

Each node is a container named `clab-mira-network-<lab id>-<node>`. On macOS, name the docker context:

```sh
docker --context colima-mira-lab exec -it clab-mira-network-m1-interfaces-routes-h1 bash
```

Use the context from `mira lab status`. On Linux, leave out `--context`. Leave `eth0` alone: it is the management
interface.

## 6. Get help, start over, finish

```sh
mira lab hint                         # next hint for the first failing check
mira lab hint --check <check-id>      # next hint for one check
mira lab check --task <task-id>       # only the checks of one task
mira lab reset                        # redeploy from scratch; your changes and results files are lost
mira lab stop                         # destroy the lab; your progress is kept
```

`mira lab solution` prints the worked solution and counts every hint as used. `--apply` runs it, and the tasks are
then recorded as assisted. `mira course` shows your progress; `mira course redo <task>` lets you redo a task yourself.

One lab is active per docker context: stop it before you start another.

## 7. The panel

```sh
mira lab panel
```

It serves tasks, checks, hints and your course progress in the browser on `127.0.0.1:13100`, and is meant for a
single-user machine. It has no live traffic view for this course
([core issue #9](https://github.com/mirastacklabs-ai/mira-lab-core/issues/9)).

## Next

- [Connect the AI tutor](ai-tutor.md).
- Read the [concept page](README.md) for the module you are on.
- When you stop for the day: `mira lab stop`, then `mira vm down` on macOS if you used `mira vm up`.
