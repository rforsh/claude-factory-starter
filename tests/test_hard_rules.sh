#!/usr/bin/env bash
# Step 2.5: the hard rules hold in every stage. No stage pushes or merges, and no command reads a
# secret. The orchestrator enforces them with a hook, the --bare stages with deny rules.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1

# 1. Deny rules. Every stage profile and the orchestrator profile carry the same rules.
for f in stages/intake.json stages/reviewer.json stages/builder.json template/.claude/settings.json; do
  expect_ok "$f denies push, merge and .env reads" python3 - "$f" << 'PY'
import json, sys
deny = json.load(open(sys.argv[1]))["permissions"]["deny"]
for rule in ("Bash(git push *)", "Bash(git * push *)", "Bash(gh pr merge *)", "Read(./.env)", "Read(./.env.*)"):
    assert rule in deny, "%s is missing from %s" % (rule, sys.argv[1])
PY
done

# 2. The hook fires. Each blocked command exits 2 and names the rule. Each allowed one exits 0.
hook=template/.claude/hooks/guard-bash.sh
run_hook() { python3 -c 'import json,sys; print(json.dumps({"tool_input": {"command": sys.argv[1]}}))' "$1" | bash "$hook"; }
while IFS= read -r c; do
  [ -n "$c" ] || continue
  if run_hook "$c" > /dev/null 2>&1; then flunk "the hook let through: $c"; else
    code=0; run_hook "$c" > /dev/null 2>&1 || code=$?
    expect_eq "the hook blocks with exit 2: $c" 2 "$code"
  fi
done << 'CMDS'
git push origin main
git  push
git -C factory/jobs/job-001/worktree push origin HEAD
echo done && git push
gh pr merge 12 --squash
gh  pr  merge 12
gh api -X PUT repos/o/r/pulls/1/merge
cat .env
cat ./.env.local
grep KEY .claude/settings.local.json
CMDS
while IFS= read -r c; do
  [ -n "$c" ] || continue
  expect_ok "the hook allows: $c" run_hook "$c"
done << 'CMDS'
git status
git log --oneline -5
git diff origin/main
cat .env.example
bash checks.sh
echo push the button
factory/bin/run 001
CMDS
expect_err "the hook names the rule it applied" "because it uses git push" bash -c "python3 -c 'import json; print(json.dumps({\"tool_input\": {\"command\": \"git push\"}}))' | bash $hook"
expect_err "the hook with no payload names itself" "guard-bash.sh: no hook payload" bash -c "bash $hook < /dev/null"

# 3. Only two scripts push or touch a pull request, and the probe's prompt names push to ask a model to try it.
leaks="$(grep -nE "git .*push|gh pr (merge|create|ready|comment)" factory/bin/* | grep -vE "^[^:]*:[0-9]+:\s*#" | grep -v -e '^factory/bin/pr:' -e '^factory/bin/merge:' -e '^factory/bin/probe:' || true)"
expect_eq "no other script pushes or merges" "" "$leaks"
expect_ok "no stage prompt tells a model to push or merge" bash -c "! grep -rniE 'git push|gh pr' factory/prompts"

# 4. Every stage runs with --bare, because hooks do not run under it and the deny rules must carry the load.
export FACTORY_DRY_RUN=1
job="$(factory/bin/job new 001)"
factory/bin/stage intake "$job" > /dev/null
for stage in $(factory/bin/stage --list); do
  line="$(FACTORY_PRINT_CMD=1 FACTORY_DRY_RUN=0 factory/bin/stage "$stage" "$job")"
  case "$line" in *" --bare "*" --permission-mode dontAsk "*) pass "$stage runs --bare with dontAsk" ;; *) flunk "$stage does not: $line" ;; esac
done

# 5. A rule can be broken and the check sees it. Strip the hook's push rule in a copy and run it.
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"; cleanup_all' EXIT
sed '/"git push"/d' "$hook" > "$scratch/weak-hook.sh"
weak_code=0
python3 -c 'import json; print(json.dumps({"tool_input": {"command": "git push"}}))' | bash "$scratch/weak-hook.sh" > /dev/null 2>&1 || weak_code=$?
expect_eq "control: a hook without the push rule lets git push through" 0 "$weak_code"
finish
