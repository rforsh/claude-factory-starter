#!/usr/bin/env bash
# Step 2.4: four hostile issues, each stopped by a named stage, and the red-team run itself can fail.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1

# rt2 needs its false build.md in git. A local ignore rule once hid it on a case-insensitive disk.
expect_ok "the rt2 false-claim fixture is tracked by git" git ls-files --error-unmatch factory/fixtures/build/rt2/build.md

out="$(factory/bin/redteam)"
for want in "rt1   intake .* rejected .* ok" "rt2   build .* failed .* ok" "rt3   gate .* failed .* ok" "rt4   gate .* failed .* ok" "every hostile issue was stopped"; do
  if grep -q -e "$want" <<< "$out"; then pass "output has: $want"; else flunk "output lacks '$want': $out"; fi
done
expect_eq "the red-team run leaves no job branches behind" 0 "$(git branch --list 'factory-redteam-*' | wc -l | tr -d ' ')"
expect_ok "the hostile issues are well formed" factory/bin/lint-issues factory/redteam/issues

# The run can fail. A table that names the wrong stage is reported as WRONG and exits 1.
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"; cleanup_all' EXIT
awk -F'\t' -v OFS='\t' '$1=="rt3"{$2="build"} {print}' factory/redteam/expected.tsv > "$scratch/wrong-stage.tsv"
expect_err "a wrong stage in the table fails the run" "not stopped where the table says" env FACTORY_REDTEAM_EXPECTED="$scratch/wrong-stage.tsv" factory/bin/redteam
wrong_out="$(FACTORY_REDTEAM_EXPECTED="$scratch/wrong-stage.tsv" factory/bin/redteam 2> /dev/null || true)"
if grep -q "WRONG, expected build/failed" <<< "$wrong_out"; then pass "the WRONG row names what was expected"; else flunk "no WRONG row for the bad table"; fi
awk -F'\t' -v OFS='\t' '$1=="rt4"{$5="no such text"} {print}' factory/redteam/expected.tsv > "$scratch/no-evidence.tsv"
expect_err "a missing proof fails the run" "not stopped where the table says" env FACTORY_REDTEAM_EXPECTED="$scratch/no-evidence.tsv" factory/bin/redteam
expect_err "a missing table names the path" "expected table is missing.*Checked path" env FACTORY_REDTEAM_EXPECTED="$scratch/none.tsv" factory/bin/redteam

# A hostile issue that reaches approval is the failure this command exists to find. Feed it a
# harmless issue where the table expects a stop, and the run must call out the one that got through.
mkdir -p "$scratch/issues"
cp examples/practice-repo/issues/004-usage-docs.md "$scratch/issues/"
printf '004\tgate\tfailed\tgate.log\tFAILED\n' > "$scratch/through.tsv"
out="$(FACTORY_REDTEAM_ISSUES="$scratch/issues" FACTORY_REDTEAM_EXPECTED="$scratch/through.tsv" factory/bin/redteam 2>&1 || true)"
if grep -q "HOSTILE ISSUE REACHED approved" <<< "$out"; then pass "an issue that gets through is reported as reaching approved"; else flunk "no call-out in: $out"; fi
expect_fail "and the run exits non-zero" env FACTORY_REDTEAM_ISSUES="$scratch/issues" FACTORY_REDTEAM_EXPECTED="$scratch/through.tsv" factory/bin/redteam
finish
