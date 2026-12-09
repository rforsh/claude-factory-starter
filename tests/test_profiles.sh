#!/usr/bin/env bash
# Step 1.3: each kind of stage has its own profile, and a profile that loosens a rule fails.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1

expect_ok "every shipped profile holds its rules" python3 factory/lib/profiles.py "$ROOT"
for p in intake reviewer builder; do
  expect_ok "probe prints the $p profile" factory/bin/probe "$p"
done
expect_err "probe with no profile names the folder" "factory/bin/probe:.*Checked path" factory/bin/probe
expect_err "probe with an unknown profile names the file" "no such profile.*Checked path" factory/bin/probe nope

# Break one rule at a time in a scratch copy and watch the check fail.
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch" "$FACTORY_JOBS_DIR"' EXIT
mutate() { # mutate <profile> <python statement that edits p>
  rm -rf "$scratch/stages"
  cp -R stages "$scratch/stages"
  python3 - "$scratch/stages/$1.json" "$2" <<'PY'
import json, sys
path, expr = sys.argv[1], sys.argv[2]
p = json.load(open(path))
exec(expr)
json.dump(p, open(path, "w"))
PY
}
mutate reviewer 'p["permissions"]["allow"].append("Bash(curl *)")'
expect_err "a reviewer with a Bash rule fails" "must not allow any Bash" python3 factory/lib/profiles.py "$scratch"
mutate intake 'p["sandbox"]["network"]["allowedDomains"].append("example.com")'
expect_err "an intake profile with network fails" "no network domains" python3 factory/lib/profiles.py "$scratch"
mutate builder 'p["sandbox"]["allowUnsandboxedCommands"] = True'
expect_err "a builder that may leave the sandbox fails" "allowUnsandboxedCommands" python3 factory/lib/profiles.py "$scratch"
mutate builder 'p["permissions"]["deny"].remove("Bash(git push *)")'
expect_err "a builder that may push fails" "git push" python3 factory/lib/profiles.py "$scratch"
mutate builder 'p["sandbox"]["network"]["allowedDomains"].append("*")'
expect_err "a wildcard domain fails" "wildcard" python3 factory/lib/profiles.py "$scratch"
finish
