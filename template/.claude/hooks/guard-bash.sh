#!/usr/bin/env bash
# PreToolUse hook for Bash in the orchestrator session.
# Denies commands only the factory scripts may run: git push and gh pr merge.
# Hooks do not run under --bare, so each stage profile carries the same two deny rules.
# Input is the hook JSON on stdin. Exit 2 blocks the call and sends stderr to the model.
set -euo pipefail

payload="$(cat)"
if [ -z "$payload" ]; then
  echo "guard-bash.sh: no hook payload on stdin at $0" >&2
  exit 1
fi

cmd="$(printf '%s' "$payload" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))')"

case "$cmd" in
  *"git push"*|*"gh pr merge"*)
    echo "guard-bash.sh: blocked '$cmd'. Only factory/bin scripts push branches and merge pull requests." >&2
    exit 2
    ;;
esac
exit 0
