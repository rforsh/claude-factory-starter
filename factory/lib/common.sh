# shellcheck shell=bash
# Shared helpers for the factory/bin scripts. Source this file, do not run it.

FACTORY_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
FACTORY_JOBS_DIR="${FACTORY_JOBS_DIR:-$FACTORY_ROOT/factory/jobs}"
FACTORY_ISSUES_DIR="${FACTORY_ISSUES_DIR:-$FACTORY_ROOT/examples/practice-repo/issues}"
FACTORY_BRANCH_PREFIX="${FACTORY_BRANCH_PREFIX:-factory}"
# Resolve the python interpreter once and pass it down to child scripts. A version manager's shim
# adds a fifth of a second to every start, and one job starts python dozens of times.
if [ -z "${FACTORY_PY:-}" ]; then
  FACTORY_PY="$(python3 -c 'import sys; print(sys.executable)' 2> /dev/null || true)"
  [ -n "$FACTORY_PY" ] || FACTORY_PY=python3
fi
export FACTORY_ROOT FACTORY_JOBS_DIR FACTORY_ISSUES_DIR FACTORY_BRANCH_PREFIX FACTORY_PY

# die <command> <message> <path>: every error names the command and the path it failed on.
die() {
  echo "$1: $2. Checked path: $3" >&2
  exit "${4:-1}"
}

# require_job <command> <job>: the job folder must exist. Sets JOB_DIR.
require_job() {
  [ -n "${2:-}" ] || die "$1" "a job is required, for example job-001" "$FACTORY_JOBS_DIR"
  # A job id is job- and letters or digits, so it can never name a parent folder like ".." or hold a slash.
  case "$2" in
    job-*[!A-Za-z0-9]* | job-) die "$1" "'$2' is not a job id, a job id is job- and letters or digits" "$FACTORY_JOBS_DIR" ;;
    job-*) ;;
    *) die "$1" "'$2' is not a job id, a job id is job- and letters or digits" "$FACTORY_JOBS_DIR" ;;
  esac
  JOB_DIR="$FACTORY_JOBS_DIR/$2"
  [ -d "$JOB_DIR" ] || die "$1" "no such job '$2'" "$JOB_DIR"
}

# job_get <job> <field>: read one field from job.json.
job_get() { "$FACTORY_PY" "$FACTORY_ROOT/factory/lib/job.py" get "$1" "$2"; }

# job_set <job> key=value ...: write fields through the one writer that checks them.
job_set() { "$FACTORY_PY" "$FACTORY_ROOT/factory/lib/job.py" set "$@"; }
