#!/usr/bin/env bash
# Proof that STARTER_PROMPT.md rebuilds the step-0 tree.
# Usage: scripts/prove-starter.sh [scratch-dir]
# Runs the prompt through `claude -p` in an empty scratch repo, then compares the
# files it made with scripts/step0-files.txt. Needs the claude CLI and an
# ANTHROPIC_API_KEY or a logged-in session. Exit 0 means the file lists match.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
prompt="$root/STARTER_PROMPT.md"
list="$root/scripts/step0-files.txt"
for f in "$prompt" "$list"; do
  [ -f "$f" ] || { echo "prove-starter.sh: missing $f" >&2; exit 1; }
done
command -v claude >/dev/null 2>&1 || { echo "prove-starter.sh: claude CLI not on PATH" >&2; exit 1; }

scratch="${1:-$(mktemp -d)}"
[ -z "$(ls -A "$scratch" 2>/dev/null)" ] || { echo "prove-starter.sh: scratch dir $scratch is not empty" >&2; exit 1; }
git -C "$scratch" init -q

# The prompt is the fenced block under the "The prompt" heading.
body="$(awk '/^## The prompt/{h=1} h&&/^````/{n++; next} h&&n==1{print}' "$prompt")"
[ -n "$body" ] || { echo "prove-starter.sh: no fenced prompt found in $prompt" >&2; exit 1; }

(cd "$scratch" && printf '%s\n' "$body" | claude -p --permission-mode acceptEdits --max-turns 80 >/dev/null)

# The list names the skeleton the prompt builds. DESIGN.md, the curriculum and the prompt itself are inputs, not outputs.
(cd "$scratch" && find . -path ./.git -prune -o -type f -print | sed 's|^\./||' | sort) > "$scratch/.made.txt"
sort "$list" > "$scratch/.want.txt"
if diff "$scratch/.want.txt" "$scratch/.made.txt"; then
  echo "prove-starter.sh: file lists match ($(wc -l < "$list" | tr -d ' ') files)"
else
  echo "prove-starter.sh: file lists differ, see diff above (scratch: $scratch)" >&2
  exit 1
fi
