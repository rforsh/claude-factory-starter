#!/usr/bin/env bash
# Step 1.7: a table, not a prompt, turns a risk rating into the reviewer set, and every review
# file must open with a verdict.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1
export FACTORY_DRY_RUN=1

# Docs only, low risk: one cheap code lens and a docs lens.
j4="$(factory/bin/job new 004)"
factory/bin/stage intake "$j4" > /dev/null
expect_eq "low risk with docs routes to haiku and docs" "code:haiku docs:haiku" "$(factory/bin/reviewers "$j4" | paste -sd' ' -)"

# Medium risk touching the filesystem.
j5="$(factory/bin/job new 005)"
factory/bin/stage intake "$j5" > /dev/null
expect_eq "medium risk with filesystem routes to sonnet twice" "code:sonnet filesystem:sonnet" "$(factory/bin/reviewers "$j5" | paste -sd' ' -)"
expect_eq "reviewers are recorded in job.json" '["code:sonnet", "filesystem:sonnet"]' "$(python3 factory/lib/job.py get "$j5" reviewers)"

# High risk with security and network adds the strong model and both lenses.
printf '{"decision":"accept","risk":"high","surfaces":["security","network"],"reason":"x"}' > "$FACTORY_JOBS_DIR/$j5/intake.json"
expect_eq "high risk routes to opus plus both surface lenses" "code:opus network:sonnet security:opus" "$(factory/bin/reviewers "$j5" | paste -sd' ' -)"

# A value the table does not hold exits non-zero and prints the valid keys.
printf '{"decision":"accept","risk":"extreme","surfaces":[],"reason":"x"}' > "$FACTORY_JOBS_DIR/$j5/intake.json"
expect_err "an unknown risk prints the valid risks" "valid risks are: low, medium, high" factory/bin/reviewers "$j5"
printf '{"decision":"accept","risk":"low","surfaces":["telepathy"],"reason":"x"}' > "$FACTORY_JOBS_DIR/$j5/intake.json"
expect_err "an unknown surface prints the valid surfaces" "valid surfaces are: security" factory/bin/reviewers "$j5"
expect_err "reviewers before intake names the path" "intake has not run.*Checked path" factory/bin/reviewers "$(factory/bin/job new 002)"
expect_err "reviewers with no job names the folder" "factory/bin/reviewers:.*Checked path" factory/bin/reviewers

# The stages that need a diff run first, then the review stage runs one process per lens.
for s in spec build; do factory/bin/stage "$s" "$j4" > /dev/null; done
expect_ok "dry-run review runs every lens" factory/bin/stage review "$j4"
expect_ok "review-code.md exists" test -s "$FACTORY_JOBS_DIR/$j4/review-code.md"
expect_ok "review-docs.md exists" test -s "$FACTORY_JOBS_DIR/$j4/review-docs.md"
expect_eq "a clean review leaves the job queued" queued "$(python3 factory/lib/job.py get "$j4" status)"
line="$(FACTORY_PRINT_CMD=1 factory/bin/stage review "$j4" docs)"
case "$line" in *"--model haiku"*) pass "the docs lens runs on the model the table names" ;; *) flunk "no --model haiku in: $line" ;; esac
expect_err "a lens the table did not pick is refused" "not a lens the routing table picked" factory/bin/stage review "$j4" security
expect_err "a lens with a path in it is refused" "lowercase letters only" factory/bin/stage review "$j4" ../x

FACTORY_DRY_VERDICT=changes factory/bin/stage review "$j4" > /dev/null
expect_eq "a CHANGES verdict marks the job changes-requested" changes-requested "$(python3 factory/lib/job.py get "$j4" status)"

# A review that does not open with a verdict fails, whatever it says after.
printf 'Looks fine to me.\n' > "$FACTORY_JOBS_DIR/$j4/review-code.md"
expect_err "free text instead of a verdict fails" "first line must be" python3 factory/lib/check.py review "$FACTORY_JOBS_DIR/$j4/review-code.md"
: > "$FACTORY_JOBS_DIR/$j4/review-code.md"
expect_err "an empty review fails" "empty" python3 factory/lib/check.py review "$FACTORY_JOBS_DIR/$j4/review-code.md"
expect_ok "the shipped routing table holds its shape" python3 factory/lib/profiles.py "$ROOT"
finish
