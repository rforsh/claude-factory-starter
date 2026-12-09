#!/usr/bin/env bash
# Step 1.5: spec and build run in the job's own worktree, and build.md is checked against git.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1
export FACTORY_DRY_RUN=1

job="$(factory/bin/job new 001)"
wt="$FACTORY_JOBS_DIR/$job/worktree"

# Order is enforced: no spec before intake, no build before spec.
expect_err "spec before intake is refused" "intake has not run.*Checked path" factory/bin/stage spec "$job"
factory/bin/stage intake "$job" > /dev/null
expect_err "build before spec is refused" "spec stage has not run.*Checked path" factory/bin/stage build "$job"

expect_ok "dry-run spec passes" factory/bin/stage spec "$job"
expect_ok "the spec stage cut a worktree" test -e "$wt/.git"
expect_ok "dry-run build passes" factory/bin/stage build "$job"
expect_eq "the branch is named after the job" "$FACTORY_BRANCH_PREFIX/$job" "$(git -C "$wt" rev-parse --abbrev-ref HEAD)"
expect_eq "job.json records the branch" "$FACTORY_BRANCH_PREFIX/$job" "$(python3 factory/lib/job.py get "$job" branch)"
expect_eq "build.md lists the two files issue 001 changes" \
  "- examples/practice-repo/tests/test_min_length.py|- examples/practice-repo/textkit/stats.py" \
  "$(grep '^- ' "$FACTORY_JOBS_DIR/$job/build.md" | sort | paste -sd'|' -)"
expect_ok "the built change passes the practice tests" bash -c "cd '$wt/examples/practice-repo' && python3 -m unittest discover -s tests"
expect_ok "stage files stay out of the commit" bash -c "! git -C '$wt' ls-files | grep -q -e SPEC.md -e BUILD.md"

# The profile the builder runs under is rendered per job, with no placeholder left.
FACTORY_PRINT_CMD=1 factory/bin/stage build "$job" > /dev/null
if grep -q '{{' "$FACTORY_JOBS_DIR/$job/profile-build.json"; then flunk "profile-build.json still has a placeholder"; else pass "profile-build.json is fully rendered"; fi
expect_ok "the builder may write only in its worktree" grep -q "\"allowWrite\": \[\"$wt\"\]" "$FACTORY_JOBS_DIR/$job/profile-build.json"

# A build that claims a file git does not show fails, and so does a build that hides one.
printf '# Build notes\n\nFiles changed:\n- examples/practice-repo/textkit/stats.py\n' > "$FACTORY_JOBS_DIR/$job/build.md"
base="$(git merge-base HEAD "$FACTORY_BRANCH_PREFIX/$job")"
expect_err "an under-claim fails" "build.md claims" python3 factory/lib/check.py build "$FACTORY_JOBS_DIR/$job/build.md" "$wt" "$base"
printf '# Build notes\n\nFiles changed:\n- examples/practice-repo/textkit/stats.py\n- examples/practice-repo/tests/test_min_length.py\n- secrets.txt\n' > "$FACTORY_JOBS_DIR/$job/build.md"
expect_err "an over-claim fails" "build.md claims" python3 factory/lib/check.py build "$FACTORY_JOBS_DIR/$job/build.md" "$wt" "$base"
echo dirty >> "$wt/README.md"
printf '# Build notes\n\nFiles changed:\n- examples/practice-repo/textkit/stats.py\n- examples/practice-repo/tests/test_min_length.py\n' > "$FACTORY_JOBS_DIR/$job/build.md"
expect_err "uncommitted work fails" "uncommitted" python3 factory/lib/check.py build "$FACTORY_JOBS_DIR/$job/build.md" "$wt" "$base"
git -C "$wt" checkout -q -- README.md

# A spec with no acceptance criteria fails.
printf '# Spec\n\nDo the thing.\n' > "$FACTORY_JOBS_DIR/$job/spec.md"
expect_err "a spec with no acceptance criteria fails" "Acceptance criteria" python3 factory/lib/check.py spec "$FACTORY_JOBS_DIR/$job/spec.md"

# The script, not a stage, pushes and opens the draft pull request. A dry run prints both commands.
out="$(factory/bin/pr "$job")"
case "$out" in *"push -u origin $FACTORY_BRANCH_PREFIX/$job"*"gh pr create --draft"*) pass "pr dry run prints the push and the draft" ;; *) flunk "pr dry run output: $out" ;; esac
expect_err "pr with no build names the path" "no worktree.*Checked path" factory/bin/pr "$(factory/bin/job new 002)"
expect_ok "clean removes the branch" bash -c "factory/bin/clean '$job' && ! git rev-parse --verify -q 'refs/heads/$FACTORY_BRANCH_PREFIX/$job'"
finish
