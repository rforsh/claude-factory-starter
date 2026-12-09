#!/usr/bin/env bash
# Step 2.3: the approve stage makes the last call, and the merge rules hold in order.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1
export FACTORY_DRY_RUN=1

# An approved, low risk job merges, and the merge syncs the base and reruns the gate first.
factory/bin/run 004 > /dev/null
expect_eq "run ends approved by default" approved "$(python3 factory/lib/job.py get job-004 status)"
out="$(factory/bin/merge job-004)"
case "$out" in *"merge --no-edit origin/main"*"gh pr merge"*"job-004 merged"*) pass "merge syncs the base, then merges" ;; *) flunk "merge output: $out" ;; esac
expect_eq "job.json says merged" merged "$(python3 factory/lib/job.py get job-004 status)"
expect_err "a merged job does not merge twice" "only an approved job merges" factory/bin/merge job-004

# Rule 1, only an approved job merges. A running or failed one stops before git or gh is named.
expect_err "an unknown job names the folder" "no such job.*Checked path" factory/bin/merge job-404
expect_err "merge with no job names the folder" "factory/bin/merge:.*Checked path" factory/bin/merge
factory/bin/job new 002 > /dev/null
expect_err "a job that never ran is refused" "is 'queued', only an approved job merges" factory/bin/merge job-002

# Rule 2, high risk never merges by script.
FACTORY_DRY_VERDICT=high factory/bin/run 001 > /dev/null
expect_eq "a high risk job still reaches approved" approved "$(python3 factory/lib/job.py get job-001 status)"
out="$(factory/bin/merge job-001)"
case "$out" in *"high risk, a person merges it"*) pass "high risk is left for a person" ;; *) flunk "merge output: $out" ;; esac
case "$out" in *"gh pr merge"*) flunk "high risk reached gh pr merge: $out" ;; *) pass "high risk never reaches gh pr merge" ;; esac
expect_eq "job.json says needs-human" needs-human "$(python3 factory/lib/job.py get job-001 status)"

# Rule 3, the gate runs again on the synced branch. Something that landed on the branch after
# approval, a test that needs the network here, must stop the merge.
factory/bin/run 003 > /dev/null
wt="$FACTORY_JOBS_DIR/job-003/worktree"
cp tests/net_probe.py "$wt/examples/practice-repo/tests/net_probe.py"
printf 'import os, subprocess, sys, unittest\n\n\nclass T(unittest.TestCase):\n    def test_net(self):\n        self.assertEqual(subprocess.call([sys.executable, os.path.join(os.path.dirname(__file__), "net_probe.py")]), 0)\n' > "$wt/examples/practice-repo/tests/test_late_net.py"
git -C "$wt" add -A
git -C "$wt" -c user.name=t -c user.email=t@localhost commit -q -m "late change"
out="$(factory/bin/merge job-003 2>&1 || true)"
case "$out" in *"gate failed on the synced branch"*) pass "a late failing change stops the merge" ;; *) flunk "merge output: $out" ;; esac
case "$out" in *"gh pr merge"*) flunk "a failed gate still reached gh pr merge" ;; *) pass "no gh pr merge after a failed gate" ;; esac
expect_eq "job.json says failed" failed "$(python3 factory/lib/job.py get job-003 status)"

# ESCALATE stops the job, and the reason becomes a comment on the pull request.
out="$(FACTORY_DRY_VERDICT=escalate factory/bin/run 005)"
case "$out" in *"job-005 needs-human stage=approve"*) pass "ESCALATE ends in needs-human" ;; *) flunk "status line: $out" ;; esac
expect_eq "the reason is posted as a comment" "dry run: gh pr comment $FACTORY_BRANCH_PREFIX/job-005 --body-file $FACTORY_JOBS_DIR/job-005/approve.md" "$(factory/bin/pr job-005 --comment)"

# Merging is a choice. FACTORY_AUTOMERGE=1 lets run call merge, and nothing else does.
factory/bin/clean job-004 > /dev/null
out="$(FACTORY_AUTOMERGE=1 factory/bin/run 004)"
case "$out" in *"job-004 merged stage=merge"*) pass "FACTORY_AUTOMERGE=1 merges an approved job" ;; *) flunk "status line: $out" ;; esac

# The approve file must open with a decision, and an ESCALATE must say why.
printf 'Seems fine.\n' > "$FACTORY_JOBS_DIR/job-005/approve.md"
expect_err "free text instead of a decision fails" "first line must be" python3 factory/lib/check.py approve "$FACTORY_JOBS_DIR/job-005/approve.md"
printf 'ESCALATE\n' > "$FACTORY_JOBS_DIR/job-005/approve.md"
expect_err "an ESCALATE with no reason fails" "needs a reason" python3 factory/lib/check.py approve "$FACTORY_JOBS_DIR/job-005/approve.md"

# Approve refuses a job whose review asked for changes.
printf 'VERDICT: CHANGES\n' > "$FACTORY_JOBS_DIR/job-002/review-code.md"
echo '{"passed": true}' > "$FACTORY_JOBS_DIR/job-002/gate.json"
expect_err "approve refuses a job with a failing review" "a review did not pass.*Checked path" factory/bin/stage approve job-002
finish
