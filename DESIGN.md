# Design

This is the design that cards C1 to C3 build to, and the reference a CC 401 facilitator reads before teaching it. Rob and the operator accept or change it here, before C1 writes any code.

The factory takes an issue to a reviewed draft pull request. A shell script runs each stage as its own `claude -p` process under that stage's sandbox profile, and a script with no model in it judges the result. `docs/curriculum.md` maps each 401 step to the tag that builds each piece.

## The model

Seven stages run in a fixed order for each job. Five run a model and two are plain scripts.

| Stage | Kind | Profile | Network | Writes | Output | Pass when |
|---|---|---|---|---|---|---|
| intake | model | `stages/intake.json` | none | the job folder | `intake.json` | `decision`, `risk` and `surfaces` hold known values, and a `reject` stops the job with status `rejected` |
| spec | model | `stages/reviewer.json` | none | the job folder | `spec.md` | the file has an acceptance criteria section |
| build | model | `stages/builder.json` | package and GitHub hosts | the job worktree | commits on `factory/<job>`, `build.md` | `build.md` lists exactly the files `git diff` shows |
| gate | script | `stages/gate-srt.json` under `srt` | none | the job folder | `gate.json` | `checks.sh` exits 0 and no protected path changed |
| review | model, one run per lens | `stages/reviewer.json` | none | the job folder | `review-<lens>.md` | every file's first line is `VERDICT: PASS` |
| approve | model | `stages/reviewer.json` | none | the job folder | `approve.md` | the first line is `APPROVE` |
| merge | script | none, runs `gh` | GitHub | the base branch | the merged pull request | the gate passes again on the synced branch |

A `VERDICT: CHANGES` sends the job back to build with the review files as input. After two rounds the job stops with status `escalated`. An `ESCALATE` from approve also stops the job, and the approver's reason becomes a comment on the pull request for a person to act on.

`factory/bin/stage <stage> <job>` runs one model stage. `factory/bin/run [issue]` runs the stages in order for each queued job, at a set concurrency, and is the only thing that decides what runs next. The slash commands call these scripts and nothing else:

| Command | Calls |
|---|---|
| `/factory-intake <issue>` | `factory/bin/stage intake <job>` |
| `/factory-stage <stage> <job>` | `factory/bin/stage <stage> <job>` |
| `/factory-gate <job>` | `factory/bin/gate <job>` |
| `/factory-run [issue]` | `factory/bin/run [issue]` |
| `/factory-status` | `factory/bin/status` |
| `/factory-redteam` | `factory/bin/redteam` |

`factory/bin/reviewers <job>` reads `risk` and `surfaces` from `intake.json` and looks them up in `stages/routing.json`. The table names one model for the code lens at each risk level and an extra lens for each surface, such as `security` or `ui`. A value the table does not hold makes the script exit non-zero and print the valid keys. `factory/bin/merge <job>` merges `origin/main` into the job branch, reruns the gate and calls `gh pr merge`, so branch protection still applies.

## Why each stage is its own process

The Bash sandbox wraps one process, and subagents run inside their parent's process with the parent's sandbox. A stage that needs its own limits therefore needs its own process. Intake reads untrusted issue text, so it gets no shell and no network. The builder installs packages, so it reaches package hosts. The reviewer reads a diff and needs nothing outside the folder. Three profiles cover the model stages, and spec and approve reuse the reviewer's.

Every model stage starts the same way:

```text
claude -p --bare --setting-sources user --settings stages/<profile>.json \
  --permission-mode dontAsk --allowedTools <list> \
  --max-turns <n> --max-budget-usd <usd> --output-format json
```

`--bare` stops a branch's hooks, skills and MCP servers from loading into the stage. `--setting-sources user` stops the branch's own `.claude/settings.json` from loading, so a hostile issue that edits that file changes nothing for the next stage. Each profile sets `allowUnsandboxedCommands: false`. Intake also passes `--tools "Read,Grep,Glob,Write"` and reads the issue as quoted data from `factory/jobs/<job>/issue.md`, never from the prompt.

The orchestrator is the interactive Claude Code session the attendee types slash commands into. Its profile is the attendee harness, which lives at `template/.claude/settings.json` and is installed as `.claude/settings.json` in the attendee's repo. The root settings of this repo stay minimal (they only deny reading `.env` files), so the board and dev sessions are not sandboxed by the teaching harness. The profile allows `Bash(factory/bin/run *)` and `Bash(factory/bin/stage *)`, lists both in `excludedCommands` so each stage applies its own profile, and denies `Edit(factory/bin/**)` and `Edit(stages/**)` with `denyWrite` on both, because an excluded script the orchestrator could rewrite would run outside the sandbox.

## Where the harness lives

The attendee harness sits in `template/.claude/` because it is the one folder attendees copy, it keeps teaching rules out of the cwd settings of the repo we develop in, and verify and the step-0 tag use the same path. Install is a copy, `mkdir -p .claude && cp -R template/.claude/. .claude/`, and the installed `.claude/` is not listed in `scripts/step0-files.txt`.

## Where state lives

Each job has one folder, `factory/jobs/<job>/`, which git ignores. It holds the issue copy, every stage's output file, the stage JSON from `--output-format json`, and the job's worktree under `worktree/`.

`job.json` is the only state shared across stages. It has a fixed field list: `id`, `issue`, `source`, `stage`, `status`, `risk`, `surfaces`, `reviewers`, `round`, `branch`, `pr`, `cost_usd`, `created_at` and `updated_at`. The writer rejects any other key, writes to a temp file and renames it, and never changes `id` or `created_at`. `/factory-status` prints what the job files say and nothing it cannot read from them.

The queue is the set of issues labelled `factory`. Local issue files under `examples/practice-repo/issues/` are the default source, with the label in each file's front matter. GitHub issues are the optional second source, read and labelled through `gh` by the scripts.

`checks.sh` at the repo root is the one file that says what passing means. The gate runs the main checkout's copy inside the job worktree, so nothing a job commits can alter the test that grades it. `stages/protected-paths.txt` lists the files no job may change, one glob per line, starting with `checks.sh`, `stages/**`, `factory/bin/**`, `factory/lib/**`, `template/.claude/settings.json` and `.claude/settings.json`. The gate uses `srt` with `stages/gate-srt.json` when `srt` is installed, falls back to `sandbox-exec` on macOS or `unshare` on Linux, and refuses to run when none is available, so a check never runs with the network open.

## Rules C1 to C3 keep

1. No model stage calls `gh`, `git push` or `gh pr merge`. The stage script pushes `factory/<job>` and opens the draft pull request that says "Closes #n". Each profile denies `git push` and `gh pr merge`, and in the orchestrator session a `PreToolUse` hook denies them too, because hooks do not run under `--bare`.
2. Every model stage runs with the command line above. A stage with no profile, no caps or no `--bare` does not ship.
3. A stage passes only when its process exits 0 and its output file parses and holds a known verdict. A missing file, an empty file or an unknown first line is a fail.
4. The gate never runs a model, and a test that needs the network fails it.
5. Every script takes its required arguments as required. Every error names the command and the path it failed on.
6. `ANTHROPIC_API_KEY` comes from the environment. No `.env` is committed, only `.env.example`, and no credential goes in a committed `.claude/settings.local.json`.
7. Every loop has a bound: review rounds, `--max-turns`, `--max-budget-usd` and the run's concurrency.
8. `FACTORY_DRY_RUN=1` makes `factory/bin/stage` copy a canned output from `factory/fixtures/<stage>/` instead of starting `claude`, and record a cost of 0. `scripts/verify.sh` takes one practice issue through `factory/bin/run` this way, so the board's verify command needs no API key.

## What each piece borrows

Ideas only. No code, text or file layout comes from any third-party repository. The 401 page's step descriptions and the public Claude Code docs are the spec, and the borrowed ideas below shape how we meet it.

| Piece | Idea borrowed | From |
|---|---|---|
| The factory is files in the repo, reviewed as pull requests | A factory defined in versioned code that people and agents change through review | Warp, factory as code |
| `scripts/verify.sh` checks every profile and skill | Validate the whole definition before it applies | Warp, the validation step and its pull request check |
| intake, spec, build, review, approve | The default loop of triage, spec, implement and review, with a person brought in when needed | Warp, the default factory loop |
| Cost per job in `/factory-status` | Cost per pull request as the number a team watches and drives down | Warp, flow metrics |
| `factory/bin/run` owns the order and the retries | Deterministic code owns sequencing and acceptance, and agents work inside named phases | SSSF, code in control of the run |
| One output file per stage with a first-line verdict | A typed result that crosses each seam and the next phase reads | SSSF, envelopes |
| A stage fails unless it earns a pass | Every phase defaults to fail, and success needs a clean exit, a parsed result and green checks | SSSF, phase acceptance |
| The gate is a script, not a stage agent | A known command costs no tokens, so running the suite is code, not an agent | SSSF, code phases |
| `build.md` checked against `git diff` | Gates check what the agent claims against what is on disk | SSSF, claim checks |
| `job.json` with a fixed field list | A single record carries a run from phase to phase, refuses fields it does not know, and is replaced whole on every write | Inkwell, the run record |
| `gh`, push and the API key stay with the scripts | The credential boundary is what stops the inner tier using the outer one | Inkwell, credential-enforced nesting |
| One worktree and one set of processes per job | Best of N means N sandboxes, never N agents committing in one box | Inkwell, one sandbox per arm |
| Slash commands are thin skills over scripts | Every action the agent takes is a command a person could type, and the knowledge lives in the command | Inkwell, thin skill and fat recipe |
| `/factory-status` prints only what the files say | An orchestrator that reports state it did not read is guessing | Inkwell, the rule against startup dashboards |
| The gate runs the base copy of `checks.sh` and fails protected edits | A branch cannot edit the judge that decides it | Our immutable judge gate pattern |
| `factory/bin/reviewers` and `stages/routing.json` | A script, not a prompt, turns one risk rating into the reviewer set | Our risk-routed review pattern |

## What we left out, and why

The test for every cut is the same. 401 has under six hours of build time, and each piece must be something an attendee builds and proves in one lab.

From Warp:

- **The seven-layer stack.** We keep three layers in small form, the definition as files, a script for orchestration, and slash commands plus issue files for access. Hosted compute, pluggable inference, a central context store and the improvement layer are each a course of their own.
- **A `factory.yaml` schema.** Teaching a schema costs a lab. Three JSON profiles, one routing table and the scripts are the whole definition, and `verify.sh` validates them.
- **A foreman agent that delegates.** A model deciding the next stage is a prompt that cannot be sandboxed per stage or tested without an API key. `factory/bin/run` makes that choice in code.
- **Scorers, replay, benchmarks and self-improvement.** They need every run stored and scored. Cost per job is the one improvement number 401 keeps, and the CC-5 hand-off names what comes next.
- **Automations, webhooks and chat intake.** A `/loop` routine that drains the queue covers 401's scheduling lab with nothing to host.

From SSSF:

- **The SQLite trace mirror and its viewer.** The job folder's files are the record, and `/factory-status` reads them.
- **Resuming an agent's session across phases.** Each stage is a fresh process on purpose, because a fresh process is what carries its own sandbox.
- **A multi-provider roster.** 401 teaches Claude Code, so every model stage is `claude -p`.
- **Its own omissions.** SSSF has no branch per run, no approval phase and no merge step. 401 needs all three, so the factory adds them.

From Inkwell:

- **Disposable VMs per run.** The per-stage Bash sandbox is the isolation 401 teaches. Containers appear once as a demo, and CC-5 owns the rest.
- **Minting and revoking a key per run.** One `ANTHROPIC_API_KEY` in the environment is enough for a workshop.
- **Three command tiers.** We keep two, the orchestrator session and the stage processes. A third tier earns its place only when the factory itself runs inside a sandbox.

## Open

- The repo is private, so attendees cannot clone it. Rob picks public, template repo or a copy in a Bounteous org, and a license with it, before delivery.
- The 401 page says `/factory-run` calls `factory/bin/stage` once per stage. Here `factory/bin/run` makes those calls, so the orchestrator profile allows and excludes both scripts. G2 updates the page's Part 1 step 8 wording to match.
