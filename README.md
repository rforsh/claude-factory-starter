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
4. Follow the step labs in order. Each lab ends at a tag. If you fall behind, run `git checkout <tag>` and carry on.

To work from this repo instead, clone it and run `bash scripts/verify.sh`.

## Steps and tags

Only `step-0` exists so far. Later rows appear as each step lands.

| Step | What it adds | Tag |
|---|---|---|
| 0 | The harness in `template/.claude/` (installed as `.claude/`), empty `factory/` and `stages/`, `checks.sh`, `scripts/verify.sh`, the practice repo and its five issues | `step-0` |

## Prerequisites

- Claude Code, a current release.
- `gh`, signed in, for the optional GitHub issue path.
- `ANTHROPIC_API_KEY` in your environment for stages that run with `--bare`. Set it in your shell. Never put it in a file in this repo. `.env.example` shows the name only.
- `python3` for the practice repo's tests, and `shellcheck` for the shell lint in `scripts/verify.sh`.
- Docker, only for the container demo.

## Practice repo

`examples/practice-repo/` is a small app with a working test command and five small issue files, so the factory runs with no client repo. Local issue files are the default path. GitHub issues work as an option.
