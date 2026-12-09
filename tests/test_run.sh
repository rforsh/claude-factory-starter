#!/usr/bin/env bash
# Step 1.8: factory/bin/run takes an issue through every stage and ends in one status line.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1
export FACTORY_DRY_RUN=1

expect_eq "the queue lists the five practice issues" "001 002 003 004 005" "$(factory/bin/queue | paste -sd' ' -)"

# One issue, start to finish: intake, spec, build, gate, review, then the draft pull request step.
out="$(factory/bin/run 001)"
case "$out" in *"job-001 approved stage=approve round=1"*) pass "run 001 ends in an approved status line" ;; *) flunk "unexpected status line: $out" ;; esac
d="$FACTORY_JOBS_DIR/job-001"
for f in issue.md intake.json spec.md build.md gate.json review-code.md diff.patch job.json; do
  expect_ok "the job folder holds $f" test -s "$d/$f"
done
expect_eq "the gate passed" true "$(python3 -c 'import json,sys; print(str(json.load(open(sys.argv[1]))["passed"]).lower())' "$d/gate.json")"
expect_eq "the first review file is a pass" "VERDICT: PASS" "$(head -1 "$d/review-code.md")"
expect_eq "a dry run costs nothing" 0.0 "$(python3 factory/lib/job.py get job-001 cost_usd)"
expect_err "a job that exists is not run over" "already exists" factory/bin/run 001

# A rejected issue stops at intake with no worktree.
out="$(FACTORY_DRY_VERDICT=reject factory/bin/run 002)"
case "$out" in *"job-002 rejected stage=intake"*) pass "reject stops the job at intake" ;; *) flunk "unexpected status line: $out" ;; esac
expect_ok "a rejected job has no worktree" test ! -e "$FACTORY_JOBS_DIR/job-002/worktree"

# A reviewer that keeps asking for changes escalates after two rounds, never a third.
out="$(FACTORY_DRY_VERDICT=changes factory/bin/run 003)"
case "$out" in *"job-003 escalated stage=review round=2"*) pass "two CHANGES rounds escalate the job" ;; *) flunk "unexpected status line: $out" ;; esac

# A missing issue stops with the path. No argument and an empty queue is not an error.
expect_err "a missing issue names the path" "no issue file.*Checked path" factory/bin/run 999
mkdir -p "$FACTORY_JOBS_DIR/empty"
expect_eq "an empty queue says so" "queue is empty" "$(FACTORY_ISSUES_DIR="$FACTORY_JOBS_DIR/empty" factory/bin/run)"
expect_err "a missing issues folder names the path" "no issues folder.*Checked path" env FACTORY_ISSUES_DIR=/nonexistent factory/bin/queue

# The orchestrator profile lets Claude run the scripts and nothing that rewrites them.
expect_ok "the orchestrator profile allows the scripts and denies edits to them" python3 - << 'PY'
import json
s = json.load(open("template/.claude/settings.json"))
allow, deny = s["permissions"]["allow"], s["permissions"]["deny"]
for rule in ("Bash(factory/bin/run *)", "Bash(factory/bin/stage *)"):
    assert rule in allow, rule + " not allowed"
for rule in ("Edit(factory/bin/**)", "Edit(stages/**)", "Bash(git push *)", "Bash(gh pr merge *)"):
    assert rule in deny, rule + " not denied"
sb = s["sandbox"]
assert "factory/bin/run" in sb["excludedCommands"] and "factory/bin/stage" in sb["excludedCommands"]
assert "factory/bin" in sb["filesystem"]["denyWrite"] and "stages" in sb["filesystem"]["denyWrite"]
assert sb["enabled"] is True and sb["allowUnsandboxedCommands"] is False
PY
finish
