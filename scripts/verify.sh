#!/usr/bin/env bash
# Board verify command. Grows with each workshop step.
# Checks, in order: step-0 files, shell lint, stage profiles, skill frontmatter,
# settings and secrets rules, no third-party names, the repo's tests, the factory's
# own tests under tests/, and the dry-run factory (skipped until factory/bin/run exists).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
fail=0

bad() { echo "verify: FAIL $*" >&2; fail=1; }
ok() { echo "verify: ok   $*"; }

# 1. Every file the step-0 tree lists exists.
check_files() {
  local list="scripts/step0-files.txt" f missing=0
  [ -f "$list" ] || { bad "file list missing at $list"; return; }
  while IFS= read -r f; do
    [ -z "$f" ] && continue
    [ -e "$f" ] || { bad "missing file $f (listed in $list)"; missing=1; }
  done < "$list"
  [ "$missing" -eq 0 ] && ok "step-0 files present"
  return 0
}

# 2. Shell scripts lint clean. Falls back to a syntax check when shellcheck is absent.
check_shell() {
  local files=() f
  while IFS= read -r f; do files+=("$f"); done < <(
    find scripts template/.claude/hooks factory/bin factory/lib tests -type f \( -name '*.sh' -o -path 'factory/bin/*' \) 2>/dev/null
    echo checks.sh
  )
  if command -v shellcheck >/dev/null 2>&1; then
    if shellcheck -x -P SCRIPTDIR "${files[@]}"; then ok "shellcheck ${#files[@]} files"; else bad "shellcheck reported issues"; fi
  else
    echo "verify: warn shellcheck not installed, running bash -n only" >&2
    for f in "${files[@]}"; do bash -n "$f" || bad "syntax error in $f"; done
    ok "bash -n ${#files[@]} files"
  fi
}

# 3. Every stages/*.json parses as a JSON object. An empty stages/ folder passes.
# 4. Every skill has frontmatter with a name that matches its folder and a description.
# 5. template/.claude/settings.json parses and keeps its deny rules, the root settings stay minimal, and no secret file or key is committed.
check_json_and_skills() {
  python3 - "$root" <<'PY' || fail=1
import json, os, re, sys, glob
root = sys.argv[1]
errs = []
for p in sorted(glob.glob(os.path.join(root, "stages", "*.json"))):
    try:
        with open(p) as f:
            if not isinstance(json.load(f), dict):
                errs.append("%s: top level must be a JSON object" % p)
    except ValueError as e:
        errs.append("%s: invalid JSON (%s)" % (p, e))
for p in sorted(glob.glob(os.path.join(root, "template", ".claude", "skills", "*", "SKILL.md"))):
    folder = os.path.basename(os.path.dirname(p))
    text = open(p).read()
    m = re.match(r"---\n(.*?)\n---\n", text, re.S)
    if not m:
        errs.append("%s: no frontmatter" % p)
        continue
    fm = dict(l.split(":", 1) for l in m.group(1).splitlines() if ":" in l)
    fm = {k.strip(): v.strip() for k, v in fm.items()}
    if fm.get("name") != folder:
        errs.append("%s: name %r does not match folder %r" % (p, fm.get("name"), folder))
    if not fm.get("description"):
        errs.append("%s: description missing" % p)
sp = os.path.join(root, "template", ".claude", "settings.json")
try:
    s = json.load(open(sp))
    deny = s.get("permissions", {}).get("deny", [])
    for need in ("Bash(git push *)", "Bash(gh pr merge *)", "Read(./.env)", "Read(./.env.*)", "Read(./.claude/settings.local.json)"):
        if need not in deny:
            errs.append("%s: deny rule %s missing" % (sp, need))
    if s.get("sandbox", {}).get("enabled") is not True:
        errs.append("%s: sandbox.enabled must be true" % sp)
    if s.get("sandbox", {}).get("allowUnsandboxedCommands") is not False:
        errs.append("%s: sandbox.allowUnsandboxedCommands must be false" % sp)
except (OSError, ValueError) as e:
    errs.append("%s: cannot read settings (%s)" % (sp, e))
# The repo's own root settings must not carry the teaching harness, or every dev
# and board session opened here is sandboxed and cannot ship or merge PRs.
rp = os.path.join(root, ".claude", "settings.json")
# An attendee repo has the harness installed at this path (a byte copy of the template), which is correct there.
installed = os.path.exists(rp) and open(rp).read() == open(sp).read()
if os.path.exists(rp) and not installed:
    try:
        r = json.load(open(rp))
        if "sandbox" in r:
            errs.append("%s: root settings must not set sandbox (the harness lives in template/.claude)" % rp)
        for banned in ("Bash(git pu" "sh *)", "Bash(gh pr merge *)"):
            if banned in r.get("permissions", {}).get("deny", []):
                errs.append("%s: root settings must not deny %s" % (rp, banned))
    except (OSError, ValueError) as e:
        errs.append("%s: cannot read settings (%s)" % (rp, e))
for e in errs:
    sys.stderr.write("verify: FAIL %s\n" % e)
if errs:
    sys.exit(1)
print("verify: ok   stage profiles, skill frontmatter, settings")
PY
}

# 5b. Each stage profile holds the rule for its kind (no shell, no network, no remote writes).
check_profiles() {
  if [ ! -f factory/lib/profiles.py ]; then return 0; fi
  if python3 factory/lib/profiles.py "$root"; then ok "stage profiles hold their rules"; else bad "a stage profile breaks a rule (run: python3 factory/lib/profiles.py .)"; fi
}

# 6. No committed secrets, no settings.local.json, no third-party names.
check_hygiene() {
  local hits before="$fail"
  hits="$(find . -path ./.git -prune -o \( -name '.env' -o -name '.env.*' -o -name 'settings.local.json' \) \
       ! -name '.env.example' -type f -print)"
  if [ -n "$hits" ]; then
    bad "a secret or local settings file is present (.env or settings.local.json)"
  fi
  # Patterns are built in pieces so this file does not match itself.
  hits="$(grep -rIl --exclude-dir=.git -e "sk-ant-""[A-Za-z0-9_-]\{10,\}" . || true)"
  [ -z "$hits" ] || bad "API key shaped text in: $hits"
  hits="$(grep -rIli --exclude-dir=.git -e "zazen""codes" . || true)"
  [ -z "$hits" ] || bad "third-party name in: $hits"
  # Only report ok when this check itself found nothing, not when an earlier one failed.
  [ "$fail" -eq "$before" ] && ok "no secrets, no third-party names"
  return 0
}

# 7. The repo's own tests, through the one file that defines passing.
check_tests() {
  if bash checks.sh >/dev/null; then ok "checks.sh tests pass"; else bad "checks.sh failed (run: bash checks.sh)"; fi
}

# 7b. The factory's own tests under tests/, each one a script that exits non-zero on a failure.
check_factory_tests() {
  local t n=0
  for t in tests/test_*.sh; do
    [ -f "$t" ] || continue
    n=$((n + 1))
    if bash "$t" >/dev/null; then ok "$t"; else bad "$t failed (run: bash $t)"; fi
  done
  [ "$n" -gt 0 ] || echo "verify: skip factory tests (no tests/test_*.sh at step-0)"
  return 0
}

# 8. The factory end to end on one practice issue, dry run, no API key.
check_dry_run() {
  if [ ! -x factory/bin/run ]; then
    echo "verify: skip dry-run factory (factory/bin/run not present at step-0)"
    return 0
  fi
  # The run gets its own jobs folder and branch prefix, and is cleaned up after, so it never
  # touches a real job. It must end in an approved status line, not only exit 0.
  local tmp out
  tmp="$(mktemp -d)"
  out="$(FACTORY_DRY_RUN=1 FACTORY_JOBS_DIR="$tmp" FACTORY_BRANCH_PREFIX="factory-verify-$$" factory/bin/run 001)" || out="FAILED $out"
  FACTORY_JOBS_DIR="$tmp" FACTORY_BRANCH_PREFIX="factory-verify-$$" factory/bin/clean job-001 >/dev/null 2>&1 || true
  rm -rf "$tmp"
  case "$out" in
    "job-001 approved "*) ok "dry-run factory on issue 001: $out" ;;
    *) bad "factory/bin/run 001 did not end approved in dry-run mode, it printed: $out" ;;
  esac
}

check_files
check_shell
check_json_and_skills
check_profiles
check_hygiene
check_tests
check_factory_tests
check_dry_run

if [ "$fail" -ne 0 ]; then
  echo "verify: FAILED" >&2
  exit 1
fi
echo "verify: ok"
