#!/usr/bin/env bash
# Proof that STARTER_PROMPT.md rebuilds the step-0 tree.
# Usage: scripts/prove-starter.sh [scratch-dir]
# Runs the prompt through `claude -p` in an empty scratch repo, then compares the
# files it made with scripts/step0-files.txt, and checks the .claude/ install copy. Needs the claude CLI and an
# ANTHROPIC_API_KEY or a logged-in session. Exit 0 means the file lists match, the installed .claude/ equals template/.claude/, and verify.sh passes in the scratch repo.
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
scratch="$(cd "$scratch" && pwd)"  # absolute, so the log and lists land beside it, not inside it
git -C "$scratch" init -q

# The prompt is the fenced block under the "The prompt" heading.
body="$(awk '/^## The prompt/{h=1} h&&/^````/{n++; next} h&&n==1{print}' "$prompt")"
[ -n "$body" ] || { echo "prove-starter.sh: no fenced prompt found in $prompt" >&2; exit 1; }

# bypassPermissions lets the run write the .claude/ files. acceptEdits blocks edits under
# .claude/, so the harness files were never built (t4544). The scratch dir is throwaway.
log="${scratch%/}.claude.log"
# Strip the caller's worker variables (handoff and decision-log paths) so the nested run cannot write to
# the caller's files. Login variables and the config dir stay, since the run needs to authenticate.
unset_args=()
while IFS= read -r name; do unset_args+=(-u "$name"); done < <(compgen -e | grep -E '^(WORKER_|HOPX_)' || true)
(cd "$scratch" && printf '%s\n' "$body" | env ${unset_args[@]+"${unset_args[@]}"} claude -p --permission-mode bypassPermissions --max-turns 80 >"$log" 2>&1) \
  || { echo "prove-starter.sh: claude -p failed, see $log" >&2; exit 1; }

# The list names the skeleton the prompt builds. DESIGN.md, the curriculum and the prompt itself are inputs, not outputs.
# The comparison lists live outside the scratch tree so they never count themselves. The installed
# .claude/ is a copy of template/.claude/, so it is excluded here and compared as a copy below.
made="${scratch%/}.made.txt"
want="${scratch%/}.want.txt"
(cd "$scratch" && find . \( -path ./.git -o -path ./.claude -o -name __pycache__ \) -prune -o -type f -print | sed 's|^\./||' | sort) > "$made"
sort "$list" > "$want"
status=0
if diff "$want" "$made"; then
  echo "prove-starter.sh: file lists match ($(wc -l < "$list" | tr -d ' ') files)"
else
  echo "prove-starter.sh: file lists differ, see diff above (scratch: $scratch)" >&2
  status=1
fi
# The install step must leave .claude/ identical to template/.claude/.
# .cc-writes is a runtime folder Claude Code creates under .claude/ when it writes there.
if diff -r -x .cc-writes "$scratch/template/.claude" "$scratch/.claude"; then
  echo "prove-starter.sh: installed .claude/ matches template/.claude/"
else
  echo "prove-starter.sh: installed .claude/ missing or differs from template/.claude/ (scratch: $scratch)" >&2
  status=1
fi
# The verify.sh the prompt built must pass on the tree it built, harness installed.
if (cd "$scratch" && bash scripts/verify.sh >/dev/null); then
  echo "prove-starter.sh: verify.sh passes in the scratch repo"
else
  echo "prove-starter.sh: verify.sh failed in the scratch repo (scratch: $scratch)" >&2
  status=1
fi
exit "$status"
