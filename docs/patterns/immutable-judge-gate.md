# Pattern, an immutable judge gate

## Problem

When an agent writes the code and can also change the checks that grade it, a green result tells you only that the agent got its way. An agent that cannot make a test pass will sometimes change the test.

## The pattern

Make the gate a script with no model in it. It takes the checks from the base commit, not from the branch, runs them with no network, and fails before running anything if the branch changed the checks or the rules. The agent can propose a change to the judge in a pull request a person reads. It cannot make the change inside its own job.

## In this repository

`factory/bin/gate` fails on any path listed in `stages/protected-paths.txt`, writes the base commit's `checks.sh` into the worktree, and runs it through `factory/bin/sandbox-run`. `tests/test_gate.sh` shows a test that needs the network failing the gate and a branch that edits `checks.sh` failing it too. `factory/bin/redteam` runs both attacks.

## When not to use it

A gate is only as good as what `checks.sh` checks. If the suite is thin, an immutable gate makes a thin judgement permanent. Improve the checks through the normal review path, and let the gate hold them still while a job runs.
