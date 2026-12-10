#!/usr/bin/env bash
# Step 1.2: intake has no shell, job.json is one checked record, stage errors name the path.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
export FACTORY_DRY_RUN=1
cd "$ROOT" || exit 1

job="$(factory/bin/job new 005)"
expect_eq "new job is named after the issue" job-005 "$job"
expect_ok "dry-run intake passes" factory/bin/stage intake "$job"
expect_eq "intake copies risk into job.json" medium "$(python3 factory/lib/job.py get "$job" risk)"
expect_eq "intake copies surfaces into job.json" '["filesystem"]' "$(python3 factory/lib/job.py get "$job" surfaces)"
expect_eq "intake records a dry-run cost of 0" 0.0 "$(python3 factory/lib/job.py get "$job" cost_usd)"

# job.json refuses what it does not know.
expect_err "unknown field is refused" "unknown field" factory/bin/job set "$job" colour=red
expect_err "id never changes" "never changes" factory/bin/job set "$job" id=job-999
expect_err "bad status is refused" "status" factory/bin/job set "$job" status=great
expect_err "duplicate job is refused" "already exists" factory/bin/job new 005

# A stage that earns no pass fails: bad, empty and missing output.
printf '{"decision":"accept","risk":"extreme","surfaces":[],"reason":"x"}' > "$FACTORY_JOBS_DIR/$job/intake.json"
expect_err "unknown risk fails" "risk must be one of" python3 factory/lib/check.py intake "$FACTORY_JOBS_DIR/$job/intake.json"
: > "$FACTORY_JOBS_DIR/$job/intake.json"
expect_err "empty output fails" "empty" python3 factory/lib/check.py intake "$FACTORY_JOBS_DIR/$job/intake.json"
expect_err "missing output fails" "missing" python3 factory/lib/check.py intake "$FACTORY_JOBS_DIR/$job/none.json"

# Errors name the command and the path.
expect_err "stage with no args names the command" "factory/bin/stage:.*Checked path" factory/bin/stage
expect_err "stage with no job names the folder" "no such job.*Checked path" factory/bin/stage intake job-404
expect_err "job new with no issue names the folder" "factory/bin/job new:.*Checked path" factory/bin/job new

# A job id cannot name a parent folder, so clean can never remove more than one job.
expect_err "a job id of .. is refused" "is not a job id" factory/bin/clean ..
expect_err "a job id with a slash is refused" "is not a job id" factory/bin/clean job-001/../..
expect_err "an issue id with a slash is refused" "letters and digits only" factory/bin/job new ../x

# Intake has no shell: the command line and the profile both leave Bash out.
cmdline="$(FACTORY_PRINT_CMD=1 FACTORY_DRY_RUN=0 factory/bin/stage intake "$job")"
case "$cmdline" in *"--tools Read,Grep,Glob,Write"*) pass "intake command passes --tools without Bash" ;; *) flunk "intake command lacks the tools list: $cmdline" ;; esac
case "$cmdline" in *Bash*) flunk "intake command mentions Bash: $cmdline" ;; *) pass "intake command never names Bash" ;; esac
expect_ok "intake profile denies Bash and the network" python3 - <<'PY'
import json
p = json.load(open("stages/intake.json"))
assert "Bash" in p["permissions"]["deny"], "Bash not denied"
assert not [a for a in p["permissions"]["allow"] if a.startswith("Bash")], "Bash allowed"
assert p["sandbox"]["network"]["allowedDomains"] == [], "network open"
assert p["sandbox"]["allowUnsandboxedCommands"] is False
PY
finish
