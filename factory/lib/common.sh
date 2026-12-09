# shellcheck shell=bash
# Shared helpers for the factory/bin scripts. Source this file, do not run it.

FACTORY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FACTORY_JOBS_DIR="${FACTORY_JOBS_DIR:-$FACTORY_ROOT/factory/jobs}"
FACTORY_ISSUES_DIR="${FACTORY_ISSUES_DIR:-$FACTORY_ROOT/examples/practice-repo/issues}"
FACTORY_BRANCH_PREFIX="${FACTORY_BRANCH_PREFIX:-factory}"
export FACTORY_ROOT FACTORY_JOBS_DIR FACTORY_ISSUES_DIR FACTORY_BRANCH_PREFIX

# die <command> <message> <path>: every error names the command and the path it failed on.
die() {
  echo "$1: $2. Checked path: $3" >&2
  exit "${4:-1}"
}

# require_job <command> <job>: the job folder must exist. Sets JOB_DIR.
require_job() {
  [ -n "${2:-}" ] || die "$1" "a job is required, for example job-001" "$FACTORY_JOBS_DIR"
  JOB_DIR="$FACTORY_JOBS_DIR/$2"
  [ -d "$JOB_DIR" ] || die "$1" "no such job '$2'" "$JOB_DIR"
}

# job_get <job> <field>: read one field from job.json.
job_get() { python3 "$FACTORY_ROOT/factory/lib/job.py" get "$1" "$2"; }

# job_set <job> key=value ...: write fields through the one writer that checks them.
job_set() { python3 "$FACTORY_ROOT/factory/lib/job.py" set "$@"; }
