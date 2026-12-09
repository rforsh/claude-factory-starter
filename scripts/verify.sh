#!/usr/bin/env bash
# Board verify command. Grows with each workshop step.
set -euo pipefail
test -f README.md || { echo "verify: README.md missing" >&2; exit 1; }
echo "verify: ok"
