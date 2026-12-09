#!/usr/bin/env bash
# The one file that says what passing means. The gate runs this script and nothing else.
# Run it from a repo or a worktree root. It needs no network.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
app="$root/examples/practice-repo"
test -d "$app/tests" || { echo "checks.sh: tests folder missing at $app/tests" >&2; exit 1; }
cd "$app"
python3 -m unittest discover -s tests
