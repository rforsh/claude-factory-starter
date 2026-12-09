#!/usr/bin/env bash
# PreToolUse hook for Bash in the orchestrator session.
# Denies commands only the factory scripts may run, and commands that reach secrets:
#   - any git command with a push in it, including "git -C dir push" and "git  push"
#   - any gh command with pr and merge in it, and gh api calls that merge
#   - any mention of a .env file other than .env.example, or of settings.local.json
# Hooks do not run under --bare, so each stage profile carries matching deny rules.
# Input is the hook JSON on stdin. Exit 2 blocks the call and sends stderr to the model.
set -euo pipefail

payload="$(cat)"
if [ -z "$payload" ]; then
  echo "guard-bash.sh: no hook payload on stdin at $0" >&2
  exit 1
fi

cmd="$(printf '%s' "$payload" | python3 -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("command",""))')"

# The patterns stop at a shell separator, so "git status; echo push" is allowed and "git -C x push" is not.
reason="$(printf '%s' "$cmd" | python3 -c '
import re, sys
cmd = sys.stdin.read()
rules = [
    (r"\bgit\b[^|;&\n]*\bpush\b", "git push"),
    (r"\bgh\b[^|;&\n]*\bpr\b[^|;&\n]*\bmerge\b", "gh pr merge"),
    (r"\bgh\s+api\b[^|;&\n]*merge", "a gh api merge call"),
    (r"\.env(?!\.example\b)", "a .env file"),
    (r"settings\.local\.json", "settings.local.json"),
]
for pat, name in rules:
    if re.search(pat, cmd):
        print(name)
        break
')"

if [ -n "$reason" ]; then
  echo "guard-bash.sh: blocked '$cmd' because it uses $reason. Only factory/bin scripts push branches and merge pull requests, and nothing here reads secrets." >&2
  exit 2
fi
exit 0
