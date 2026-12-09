# Curriculum

This file is for the CC 401 facilitator and for cards C1 to C3. It maps every 401 step to the skill an attendee already has from 101, 201 or 301, and to the git tag that holds the repo as it stands at the end of that step. An attendee who falls behind checks out the tag and carries on.

## The ladder

| Level | Name |
|---|---|
| 101 | 101 Introduction to Claude |
| 201 | 201 Parallel Claude |
| 301 | 301 Harness engineering |
| 401 | 401 Sandboxed software factories at scale |

401 builds on six skills from the levels below it. 101 introduces three of them, and 201 or 301 teaches each one in depth.

| Skill | First met in 101 | Taught in depth | What 401 does with it |
|---|---|---|---|
| worktrees | not in 101 | 201 Part 2, step 2, Build: parallelize the work | one worktree per job, and many jobs at once |
| CLAUDE.md | Part 1, step 4, Project context, CLAUDE.md | 301 Part 2, step 3, Open your repo and tune its CLAUDE.md files | the factory's own `CLAUDE.md`, and issues written for an agent reader |
| hooks | not in 101 | 301 Part 2, step 5, Hooks that guard your secrets, and proof they fire | hard rules in the orchestrator session, and checks proven to fail |
| skills | Part 2, step 4, Reusable prompts, slash commands and skills | 301 Part 2, step 7, Build one review skill, then open the harness pull request | the six `/factory-*` slash commands |
| subagents | not in 101 | 301 Part 2, step 6, Build a reviewer subagent | reviewer and approver stages with read-only tools, run as processes |
| harness | Part 1, step 5, Permissions and modes | 301 Part 2, step 4, Configuration as code, settings files and permissions | one settings profile and one set of permission rules per stage |

## Step by step

Step numbers match the 401 page. Part 1 step 1 is a demo and a labelling lab, so it makes no commit and has no tag of its own. Its label edits are part of `step-1.2`. Each tag's lab lives in `docs/steps/<n>.md`, and `DESIGN.md` describes the pieces each step adds.

| 401 step | Title | Builds on | From | Tag | The tag adds |
|---|---|---|---|---|---|
| 0 | Starter prompt in an empty repo | harness | 301 Part 2, steps 3 and 4 | `step-0` | `CLAUDE.md`, the harness in `template/.claude/` (installed as `.claude/`), empty `factory/` and `stages/`, `checks.sh`, `scripts/verify.sh`, the practice repo and its five issues |
| 1.1 | Directing a fleet, a factory draining a queue | worktrees | 201 Part 2, step 2 | none, start from `step-0` | nothing; the lab labels five practice issues `factory` |
| 1.2 | `/factory-intake` and an intake stage with no shell | skills | 301 Part 2, step 7 | `step-1.2` | `/factory-intake`, `factory/bin/stage` for intake, `stages/intake.json`, the five issues labelled |
| 1.3 | The Bash sandbox in brief, then a profile for each kind of stage | harness | 301 Part 2, step 4 | `step-1.3` | `stages/builder.json` and `stages/reviewer.json`, and a probe for each profile |
| 1.4 | Permission modes and caps for each stage | harness | 301 Part 2, step 4 | `step-1.4` | `--permission-mode dontAsk`, `--allowedTools`, `--max-turns` and `--max-budget-usd` on every stage |
| 1.5 | The spec and builder stages in the job's worktree | worktrees | 201 Part 2, steps 2 and 4 | `step-1.5` | the spec and build stages, the job worktree on `factory/<job>`, the push and the draft pull request from the script |
| 1.6 | The sandbox as a gate, checks with no network | hooks | 301 Part 2, step 5 | `step-1.6` | `/factory-gate`, `factory/bin/gate`, `stages/gate-srt.json`, `stages/protected-paths.txt`, a test proving a network call fails the gate |
| 1.7 | Risk-routed review as its own stage | subagents | 301 Part 2, step 6 | `step-1.7` | `factory/bin/reviewers`, `stages/routing.json`, the review stage and its verdict files |
| 1.8 | `/factory-run` end to end on one issue | skills | 301 Part 2, step 7 | `step-1.8` | the orchestrator profile, `/factory-stage`, `/factory-run`, `factory/bin/run`, one issue taken to a reviewed draft pull request |
| 2.1 | Five issues from your own backlog | CLAUDE.md | 301 Part 2, step 3 | `step-2.1` | the five-issue backlog, written so intake can rate its risk |
| 2.2 | Background fleets, many stage runs at once | worktrees | 201 Part 2, steps 2 and 4 | `step-2.2` | `/factory-status`, `factory/bin/status`, a concurrency setting for `factory/bin/run` |
| 2.3 | The approve stage and merge rules | subagents | 301 Part 2, step 6 | `step-2.3` | the approve stage, `factory/bin/merge`, the second gate run before merge |
| 2.4 | Red-team the factory with hostile issues | harness | 301 Part 2, step 4 | `step-2.4` | `/factory-redteam`, `factory/bin/redteam`, four hostile issues, `.claude/settings.json` in the protected paths |
| 2.5 | Hard rules across every stage | hooks | 301 Part 2, step 5 | `step-2.5` | the orchestrator's `PreToolUse` hooks and each profile's deny rules for `git push` and `gh pr merge` |
| 2.6 | A routine that drains the queue | skills | 301 Part 2, step 7 | `step-2.6` | `/factory-run` set so Claude may invoke it, and the `/loop` run that drains the queue |
| 2.7 | Cost per job, the CC-5 hand-off and the pattern library | harness | 301 Part 2, step 4 | `step-2.7` | cost per job in `/factory-status`, the CC-5 list of managed sandbox keys, three pattern library entries |

## Why each step builds on that skill

- **Step 0.** The starter prompt lays down the harness 301 Part 2 built by hand, a trimmed `CLAUDE.md` plus settings with deny rules.
- **Step 1.1.** The demo shows three jobs running side by side, which is the 201 parallel build run by a script instead of a person.
- **Step 1.2.** `/factory-intake` is a skill like the 301 review skill. Its description has to say when to run it, or it never fires.
- **Steps 1.3 and 1.4.** A stage profile is the 301 settings file and permission list, written once per kind of stage and passed with `--settings`.
- **Step 1.5.** The job worktree is the 201 slice worktree, cut by `factory/bin/stage` instead of by the attendee.
- **Step 1.6.** 301 taught that a hook nobody has seen fire looks the same as one that works. The gate is a check outside the model, and the lab proves it fails before anyone trusts it.
- **Step 1.7.** Each reviewer is the 301 reviewer subagent with no Edit or Write. It runs as its own process because a subagent shares its parent's sandbox.
- **Step 1.8.** `/factory-run` is a skill like the 301 review skill. It holds no logic of its own and calls `factory/bin/run`, so a person can type the same command and get the same run.
- **Step 2.1.** An issue the factory can finish reads like a good `CLAUDE.md`, short, concrete and written for an agent reader.
- **Step 2.2.** Many jobs at once is 201's two parallel slices, made N jobs with one worktree each.
- **Step 2.3.** The approver is a read-only reviewer with a different checklist, and the merge is the 301 pull request step moved into a script.
- **Step 2.4.** The red-team round tests the 301 lesson that a deny rule naming `.env` misses `.env.local`. Each attack probes a settings, permission or sandbox gap.
- **Step 2.5.** The 301 secrets hook becomes the orchestrator's hard rules. Deny rules carry the same rules into `--bare` stages, where hooks do not run.
- **Step 2.6.** A routine fires only skills Claude may invoke itself, so the 301 skill description rule decides whether the routine runs at all.
- **Step 2.7.** The CC-5 hand-off names the sandbox and permission keys a platform team locks in managed settings. The 301 settings file gains a layer above it that no stage profile can loosen.
