#!/usr/bin/env bash
# Step 1.4: every model stage starts with the same flags, so a stage cannot run without a mode and caps.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1
export FACTORY_DRY_RUN=1

job="$(factory/bin/job new 001)"
factory/bin/stage intake "$job" > /dev/null
stages="$(factory/bin/stage --list)"
[ -n "$stages" ] || flunk "stage --list printed no stages"
for stage in $stages; do
  line="$(FACTORY_PRINT_CMD=1 FACTORY_DRY_RUN=0 factory/bin/stage "$stage" "$job" 2>&1 || true)"
  for flag in "-p" "--bare" "--setting-sources user" "--permission-mode dontAsk" "--allowedTools" "--max-turns" "--max-budget-usd" "--output-format json" "--settings"; do
    case "$line" in *" $flag"*) pass "$stage: $flag" ;; *) flunk "$stage: missing $flag in: $line" ;; esac
  done
  # The caps are numbers above zero and below a sane ceiling.
  turns="$(printf '%s' "$line" | sed -n 's/.*--max-turns \([0-9]*\).*/\1/p')"
  usd="$(printf '%s' "$line" | sed -n 's/.*--max-budget-usd \([0-9.]*\).*/\1/p')"
  if [ "${turns:-0}" -ge 1 ] && [ "${turns:-0}" -le 60 ]; then pass "$stage: turn cap $turns"; else flunk "$stage: turn cap '$turns' out of range"; fi
  if python3 -c 'import sys; v=float(sys.argv[1]); sys.exit(0 if 0 < v <= 10 else 1)' "${usd:-0}"; then pass "$stage: budget cap $usd"; else flunk "$stage: budget cap '$usd' out of range"; fi
done

# A real run without a key stops before it starts claude and names the variable.
expect_err "no key means no real run" "ANTHROPIC_API_KEY" env -u ANTHROPIC_API_KEY FACTORY_DRY_RUN=0 factory/bin/stage intake "$job"
finish
