# Pattern, one process per stage

## Problem

A sandbox wraps one process. A subagent runs inside its parent's process, so it inherits the parent's sandbox and cannot be given a tighter one. A factory whose stages are subagents of one session has one set of limits for all of them, and they must be wide enough for the stage that needs the most.

## The pattern

Run each stage as its own `claude -p` process, started by a script, with its own settings profile. Intake gets no shell. The reviewer gets no network. The builder gets package hosts and a worktree. The script passes the same flags every time: `--bare`, `--setting-sources user`, `--permission-mode dontAsk`, a tool list, a turn cap and a budget cap.

## In this repository

`factory/bin/stage` builds the command in one function. `stages/intake.json`, `stages/reviewer.json` and `stages/builder.json` are the profiles. `tests/test_stage_cmd.sh` reads every stage's command and fails if a flag is missing.

## When not to use it

A one-off task with one set of limits does not need it. The cost is a fresh process for each stage, with no shared conversation, so state has to pass through files. If a stage genuinely needs what the one before it said, put that in a file the next stage reads.
