#!/usr/bin/env bash
# Step 2.2: many jobs run at once, never more than the set concurrency, and status reads the job files.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1
export FACTORY_DRY_RUN=1

# max_overlap <trace file>: the most jobs in progress at the same moment, from first start to last end.
max_overlap() {
  python3 - "$1" << 'PY'
import sys
spans = {}
for line in open(sys.argv[1]):
    t, kind, job, _stage = line.split()
    lo, hi = spans.get(job, (float(t), float(t)))
    spans[job] = (min(lo, float(t)), max(hi, float(t)))
events = []
for lo, hi in spans.values():
    events += [(lo, 1), (hi, -1)]
cur = best = 0
for _, d in sorted(events, key=lambda e: (e[0], e[1])):
    cur += d
    best = max(best, cur)
print(best)
PY
}

expect_err "a concurrency of zero is refused" "FACTORY_CONCURRENCY must be" env FACTORY_CONCURRENCY=0 factory/bin/run
expect_err "a concurrency of nine is refused" "FACTORY_CONCURRENCY must be" env FACTORY_CONCURRENCY=9 factory/bin/run
expect_err "a concurrency that is not a number is refused" "FACTORY_CONCURRENCY must be" env FACTORY_CONCURRENCY=lots factory/bin/run
expect_eq "status with no jobs says so" "no jobs" "$(factory/bin/status)"

# Four issues at a concurrency of 2. Each stage takes a moment, so the jobs overlap.
export FACTORY_TRACE="$FACTORY_JOBS_DIR/trace-2.txt"
export FACTORY_DRY_DELAY=0.5
FACTORY_CONCURRENCY=2 factory/bin/run 001 002 003 004 > "$FACTORY_JOBS_DIR/out-2.txt"
ready="$(grep -c ' approved stage=approve' "$FACTORY_JOBS_DIR/out-2.txt" || true)"
expect_eq "all four jobs reach approved" 4 "$ready"
expect_eq "at a cap of 2 the peak was 2 jobs at once" 2 "$(max_overlap "$FACTORY_TRACE")"

# Two issues one at a time never overlap.
factory/bin/clean job-001 > /dev/null
factory/bin/clean job-002 > /dev/null
export FACTORY_TRACE="$FACTORY_JOBS_DIR/trace-1.txt"
export FACTORY_DRY_DELAY=0
FACTORY_CONCURRENCY=1 factory/bin/run 001 002 > /dev/null
expect_eq "at a cap of 1 the peak is 1" 1 "$(max_overlap "$FACTORY_TRACE")"

# Status prints what the files say and nothing else.
out="$(factory/bin/status)"
case "$out" in JOB*ISSUE*STAGE*STATUS*RISK*ROUND*) pass "status prints a header" ;; *) flunk "status header: $out" ;; esac
expect_eq "status lists four jobs, a header and a total" 6 "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
case "$out" in *"job-004"*"approved"*"low"*) pass "status shows job-004 approved at low risk" ;; *) flunk "status: $out" ;; esac
printf 'not json' > "$FACTORY_JOBS_DIR/job-003/job.json"
expect_err "an unreadable job is named with its path" "cannot read.*job-003/job.json.*Checked path" factory/bin/status
finish
