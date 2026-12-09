#!/usr/bin/env bash
# Step 2.7: every stage's cost lands in job.json, and /factory-status shows cost per job and the total.
# A fake claude stands in for the real one, so the real code path runs with no key and no network.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1

bindir="$(mktemp -d)"
trap 'rm -rf "$bindir"; cleanup_all' EXIT
cat > "$bindir/claude" << 'SH'
#!/usr/bin/env bash
# Fake claude. Logs its arguments, writes the stage output for intake, and prints a cost like the
# real --output-format json does. FAKE_CLAUDE_MODE=garbage prints text that is not JSON.
cat > /dev/null
printf '%s\n' "$*" >> "${FAKE_CLAUDE_LOG:?}"
[ "${FAKE_CLAUDE_MODE:-ok}" != fail ] || exit 3
printf '{"decision":"accept","risk":"low","surfaces":[],"reason":"fake"}' > intake.json
if [ "${FAKE_CLAUDE_MODE:-ok}" = garbage ]; then echo "not json at all"; else echo '{"total_cost_usd": 0.042, "result": "ok"}'; fi
SH
chmod +x "$bindir/claude"
export FAKE_CLAUDE_LOG="$bindir/log"
export ANTHROPIC_API_KEY=placeholder-for-the-fake-claude
export FACTORY_DRY_RUN=0

# A real (not dry) stage run records the cost the process reported, and sums across runs.
job="$(PATH="$bindir:$PATH" factory/bin/job new 001)"
expect_ok "a stage run with the fake claude passes" env PATH="$bindir:$PATH" factory/bin/stage intake "$job"
expect_eq "the stage cost is recorded" 0.042 "$(python3 factory/lib/job.py get "$job" cost_usd)"
PATH="$bindir:$PATH" factory/bin/stage intake "$job" > /dev/null
expect_eq "a second stage adds to it" 0.084 "$(python3 factory/lib/job.py get "$job" cost_usd)"
if grep -q -e "--max-budget-usd 0.25" -e "--bare" "$bindir/log"; then pass "the fake claude saw the caps and --bare"; else flunk "the fake claude saw: $(cat "$bindir/log")"; fi

# Status shows the cost per job and the total.
export FACTORY_DRY_RUN=1
j2="$(factory/bin/job new 002)"
python3 factory/lib/job.py add-cost "$j2" 1.5
out="$(factory/bin/status)"
case "$out" in *COST*) pass "status has a COST column" ;; *) flunk "no COST column: $out" ;; esac
case "$out" in *job-001*\$0.0840*) pass "job-001 shows its cost" ;; *) flunk "job-001 cost missing: $out" ;; esac
case "$out" in *job-002*\$1.5000*) pass "job-002 shows its cost" ;; *) flunk "job-002 cost missing: $out" ;; esac
case "$out" in *TOTAL*\$1.5840*) pass "status shows the total" ;; *) flunk "total missing: $out" ;; esac

# A dry run costs nothing, and the status line says so.
factory/bin/run 003 > /dev/null
case "$(factory/bin/status)" in *job-003*\$0.0000*) pass "a dry run shows a cost of zero" ;; *) flunk "job-003 is not zero" ;; esac

# Failure paths name the stage file. A process that fails, and output that is not JSON, both stop the stage.
export FACTORY_DRY_RUN=0
j4="$(factory/bin/job new 004)"
expect_err "a failing process names the stage file" "exited non-zero.*stage-intake.json" env PATH="$bindir:$PATH" FAKE_CLAUDE_MODE=fail factory/bin/stage intake "$j4"
expect_eq "a stage that crashed leaves the job failed, not running" failed "$(python3 factory/lib/job.py get "$j4" status)"
expect_err "output with no cost is refused with the path" "cannot read the stage cost.*stage-intake.json" env PATH="$bindir:$PATH" FAKE_CLAUDE_MODE=garbage factory/bin/stage intake "$j4"
expect_err "a negative cost is refused" "cost must not be negative" python3 factory/lib/job.py add-cost "$j4" -1
expect_eq "a failed stage adds no cost" 0.0 "$(python3 factory/lib/job.py get "$j4" cost_usd)"

# The hand-off and the pattern library exist and are not empty.
for f in docs/cc5-handoff.md docs/patterns/one-process-per-stage.md docs/patterns/immutable-judge-gate.md docs/patterns/risk-routed-review.md; do
  expect_ok "$f exists" test -s "$f"
done
for k in sandbox.enabled sandbox.allowUnsandboxedCommands allowManagedPermissionRulesOnly allowManagedHooksOnly; do
  if grep -q -e "$k" docs/cc5-handoff.md; then pass "the hand-off lists $k"; else flunk "the hand-off lacks $k"; fi
done
finish
