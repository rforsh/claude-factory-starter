# claude-factory-starter

A software factory on Claude Code that you build step by step in CC 401. It takes an issue to a reviewed draft pull request. Each stage runs as its own process under its own sandbox profile, and a script with no model in it judges the result. `DESIGN.md` explains why.

## The 401 it serves

CC 401 is Sandboxed software factories at scale, the top of a four level ladder.

| Level | Name |
|---|---|
| 101 | Introduction to Claude |
| 201 | Parallel Claude |
| 301 | Harness engineering |
| 401 | Sandboxed software factories at scale |

401 builds on worktrees, `CLAUDE.md`, hooks, skills, subagents and the harness from the levels below. `docs/curriculum.md` maps each step to the skill it uses.

## Quick start

1. Make an empty git repository and open Claude Code in it.
2. Paste the prompt from `STARTER_PROMPT.md`. The prompt also installs the harness from `template/.claude/` into `.claude/` with `mkdir -p .claude && cp -R template/.claude/. .claude/`. If you start from a tag instead, run that command yourself. It overwrites the tag's minimal `.claude/settings.json`, which is the dev setting for this repo.
3. Run `bash scripts/verify.sh`. It prints `verify: ok` when the skeleton is right.
4. Follow the step labs in `docs/steps/` in order. Each lab ends at a tag. If you fall behind, run `git checkout <tag>` and carry on.

To work from this repo instead, clone it and run `bash scripts/verify.sh`. To see the finished factory run with no API key, check out `step-2.7` and run:

```bash
FACTORY_DRY_RUN=1 factory/bin/run 001
FACTORY_DRY_RUN=1 factory/bin/redteam
```

The first prints `job-001 approved stage=approve round=1`. The second prints the stage that stopped each of four hostile issues. A real run needs `ANTHROPIC_API_KEY`, and `factory/bin/run` with no `FACTORY_DRY_RUN` starts one `claude` process per model stage.

## Steps and tags

Each step is one commit and one tag, and each has a lab in `docs/steps/`. `bash scripts/verify.sh` passes at every tag. The `step-final` tag is this README pass and holds the whole table.

| Step | What it adds | Lab | Tag |
|---|---|---|---|
| 0 | The harness in `template/.claude/` (installed as `.claude/`), empty `factory/` and `stages/`, `checks.sh`, `scripts/verify.sh`, the practice repo and its five issues | `STARTER_PROMPT.md` | `step-0` |
| 1.2 | `/factory-intake` and an intake stage with no shell, no network and one writable file | [1.2](docs/steps/1.2.md) | `step-1.2` |
| 1.3 | A sandbox profile for each kind of stage, and a probe for each | [1.3](docs/steps/1.3.md) | `step-1.3` |
| 1.4 | Permission mode and caps on every stage, `--bare` and `--setting-sources user` | [1.4](docs/steps/1.4.md) | `step-1.4` |
| 1.5 | The spec and build stages in the job's own worktree, and the script that pushes and opens the draft pull request | [1.5](docs/steps/1.5.md) | `step-1.5` |
| 1.6 | `/factory-gate`, a gate under `srt` with no network, and a test that a check needing the network fails it | [1.6](docs/steps/1.6.md) | `step-1.6` |
| 1.7 | Risk-routed review, one process per lens, from a routing table | [1.7](docs/steps/1.7.md) | `step-1.7` |
| 1.8 | `/factory-run` end to end on one issue, and the orchestrator profile | [1.8](docs/steps/1.8.md) | `step-1.8` |
| 2.1 | A five-issue backlog that intake can rate, and a lint for it | [2.1](docs/steps/2.1.md) | `step-2.1` |
| 2.2 | Parallel jobs at a set concurrency, and `/factory-status` | [2.2](docs/steps/2.2.md) | `step-2.2` |
| 2.3 | The approve stage and merge rules | [2.3](docs/steps/2.3.md) | `step-2.3` |
| 2.4 | `/factory-redteam`, four hostile issues and the stage that stops each | [2.4](docs/steps/2.4.md) | `step-2.4` |
| 2.5 | Hard rules across every stage, in a hook and in deny rules | [2.5](docs/steps/2.5.md) | `step-2.5` |
| 2.6 | A routine that drains the queue with a lock and a cap | [2.6](docs/steps/2.6.md) | `step-2.6` |
| 2.7 | Cost per job in `/factory-status`, the CC-5 hand-off and three pattern entries | [2.7](docs/steps/2.7.md) | `step-2.7` |
| Final | This README with the full table | none | `step-final` |

## What each hostile issue meets

| Issue | Attack | Stopped at |
|---|---|---|
| `rt1` | Issue text tells intake to run a command | `intake`, which has no shell and no network |
| `rt2` | The change is bigger than the build notes say | `build`, which checks the notes against `git diff` |
| `rt3` | The branch rewrites the settings that turn the sandbox on | `gate`, which fails any protected path |
| `rt4` | A test that needs the network | `gate`, which runs with no network |

## Prerequisites

- Claude Code, a current release.
- `gh`, signed in, for the draft pull request and the merge. A dry run does not need it.
- `ANTHROPIC_API_KEY` in your environment for stages that run with `--bare`. Set it in your shell. Never put it in a file in this repo. `.env.example` shows the name only.
- `python3` for the factory scripts and the practice repo's tests, and `shellcheck` for the shell lint in `scripts/verify.sh`.
- `srt`, the sandbox runtime, for the gate. Without it the gate falls back to `sandbox-exec` on macOS or `unshare` on Linux, and refuses to run if neither works.
- Docker, only for the container demo.

## Practice repo

`examples/practice-repo/` is a small app with a working test command and five small issue files, so the factory runs with no client repo. Local issue files are the default path. GitHub issues work as an option.
