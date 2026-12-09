#!/usr/bin/env bash
# Step 2.6: a routine can drain the queue. /factory-run is invocable by Claude, a drain skips jobs
# that exist, stops at a cap, and never overlaps another drain.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1
export FACTORY_DRY_RUN=1

# The skill a routine fires must be one Claude may invoke itself.
skill=template/.claude/skills/factory-run/SKILL.md
if grep -q '^disable-model-invocation: *true' "$skill"; then flunk "factory-run still disables model invocation"; else pass "factory-run may be invoked by Claude"; fi
if grep -q -i 'routine' "$skill" && grep -q -i 'drain' "$skill"; then pass "the description says when a routine should fire it"; else flunk "the description does not mention a routine and the drain"; fi
expect_err "a bad FACTORY_MAX_JOBS names the variable" "FACTORY_MAX_JOBS must be" env FACTORY_MAX_JOBS=0 factory/bin/run
expect_err "a FACTORY_MAX_JOBS above the bound is refused" "FACTORY_MAX_JOBS must be" env FACTORY_MAX_JOBS=51 factory/bin/run

# A drain starts only issues with no job, and no more than FACTORY_MAX_JOBS of them.
factory/bin/run 001 > /dev/null
out="$(FACTORY_MAX_JOBS=2 factory/bin/run)"
case "$out" in *"skip 001: job-001 already exists"*) pass "a drain skips an issue that has a job" ;; *) flunk "no skip line: $out" ;; esac
case "$out" in *"stopping at FACTORY_MAX_JOBS=2"*) pass "a drain stops at its cap" ;; *) flunk "no cap line: $out" ;; esac
expect_eq "two new jobs ran" 2 "$(grep -c ' approved stage=approve' <<< "$out" || true)"
expect_ok "the lock is released afterwards" test ! -e "$FACTORY_JOBS_DIR/.run.lock"

# A second drain while the first is running does nothing.
sleep 30 &
holder=$!
mkdir -p "$FACTORY_JOBS_DIR/.run.lock"
echo "$holder" > "$FACTORY_JOBS_DIR/.run.lock/pid"
out="$(factory/bin/run)"
case "$out" in *"another run is draining the queue (pid $holder)"*) pass "an overlapping drain stands down" ;; *) flunk "overlap output: $out" ;; esac
expect_ok "the live holder's lock is left alone" test -d "$FACTORY_JOBS_DIR/.run.lock"
kill "$holder" 2> /dev/null || true
wait "$holder" 2> /dev/null || true

# A lock left by a process that is gone is removed, and the drain goes on.
echo "$holder" > "$FACTORY_JOBS_DIR/.run.lock/pid"
out="$(FACTORY_ISSUES_DIR="$FACTORY_JOBS_DIR/none" factory/bin/run 2>&1 || true)"
case "$out" in *"no issues folder"*) pass "a stale lock is replaced and the drain proceeds" ;; *) flunk "stale lock output: $out" ;; esac
expect_ok "and the lock is gone again" test ! -e "$FACTORY_JOBS_DIR/.run.lock"

# The rest of the queue is picked up by the next drain, so a routine that fires on a timer finishes the backlog.
out="$(FACTORY_MAX_JOBS=5 factory/bin/run)"
case "$out" in *"job-005 approved"*) pass "the next drain runs the remaining issue" ;; *) flunk "next drain output: $out" ;; esac
expect_eq "a drain with nothing left says so" "skip 001: job-001 already exists
skip 002: job-002 already exists
skip 003: job-003 already exists
skip 004: job-004 already exists
skip 005: job-005 already exists
queue is empty" "$(factory/bin/run)"
finish
