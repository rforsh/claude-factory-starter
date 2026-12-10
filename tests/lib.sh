# shellcheck shell=bash
# Tiny assertions for the factory tests. Source this file.
# Each test runs in a scratch jobs folder so it never touches factory/jobs.
set -uo pipefail
export ROOT
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export FACTORY_JOBS_DIR FACTORY_BRANCH_PREFIX
FACTORY_JOBS_DIR="$(mktemp -d)"
# A branch prefix of its own keeps test jobs from colliding with a real run's branches.
FACTORY_BRANCH_PREFIX="factory-test-$$"

# cleanup_all: remove every worktree and branch a test made, then the scratch jobs folder.
cleanup_all() {
  local d job
  for d in "$FACTORY_JOBS_DIR"/job-*; do
    [ -d "$d" ] || continue
    job="$(basename "$d")"
    FACTORY_JOBS_DIR="$FACTORY_JOBS_DIR" "$ROOT/factory/bin/clean" "$job" > /dev/null 2>&1 || true
  done
  rm -rf "$FACTORY_JOBS_DIR"
}
trap cleanup_all EXIT
failures=0

pass() { echo "  ok   $1"; }
flunk() { echo "  FAIL $1" >&2; failures=$((failures + 1)); }

# expect_ok <name> <cmd...>: the command must exit 0.
expect_ok() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then pass "$name"; else flunk "$name (command failed: $*)"; fi; }

# expect_fail <name> <cmd...>: the command must exit non-zero.
expect_fail() { local name="$1"; shift; if "$@" >/dev/null 2>&1; then flunk "$name (command passed: $*)"; else pass "$name"; fi; }

# expect_err <name> <pattern> <cmd...>: non-zero exit and stderr must match the pattern.
expect_err() {
  local name="$1" pat="$2" err; shift 2
  if err="$("$@" 2>&1 >/dev/null)"; then flunk "$name (command passed: $*)"; return; fi
  if grep -q -e "$pat" <<< "$err"; then pass "$name"; else flunk "$name (stderr lacked '$pat': $err)"; fi
}

# expect_eq <name> <want> <got>
expect_eq() { if [ "$2" = "$3" ]; then pass "$1"; else flunk "$1 (want '$2', got '$3')"; fi; }

finish() { [ "$failures" -eq 0 ] || { echo "$(basename "$0"): $failures failed" >&2; exit 1; }; echo "$(basename "$0"): ok"; }
