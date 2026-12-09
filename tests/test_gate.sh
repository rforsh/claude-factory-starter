#!/usr/bin/env bash
# Step 1.6: the gate runs checks.sh under a sandbox with no network, and it fails when a check
# needs the network, when a protected path changed, or when no sandbox is available.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1
export FACTORY_DRY_RUN=1

# The probe is the control. It connects when nothing blocks it and fails under the sandbox.
expect_ok "control: the probe connects with no sandbox" python3 tests/net_probe.py
expect_fail "the sandbox blocks the probe" factory/bin/sandbox-run "$ROOT" -- python3 tests/net_probe.py
expect_err "sandbox-run names the mechanism" "sandbox-run: using" factory/bin/sandbox-run "$ROOT" -- python3 tests/net_probe.py
expect_ok "the sandbox still runs a command with no network use" factory/bin/sandbox-run "$ROOT" -- python3 -c "print(1)"
expect_err "no sandbox means no run" "refusing to run with the network open" env FACTORY_SANDBOX=none factory/bin/sandbox-run "$ROOT" -- true
expect_err "sandbox-run with no folder names the path" "factory/bin/sandbox-run:.*Checked path" factory/bin/sandbox-run

job="$(factory/bin/job new 001)"
wt="$FACTORY_JOBS_DIR/$job/worktree"
expect_err "gate before build names the worktree" "no worktree.*Checked path" factory/bin/gate "$job"
for s in intake spec build; do factory/bin/stage "$s" "$job" > /dev/null; done

expect_ok "gate passes on the canned change" factory/bin/gate "$job"
expect_eq "gate.json says passed" true "$(python3 -c 'import json,sys; print(str(json.load(open(sys.argv[1]))["passed"]).lower())' "$FACTORY_JOBS_DIR/$job/gate.json")"
expect_eq "gate.json says the network was denied" denied "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["network"])' "$FACTORY_JOBS_DIR/$job/gate.json")"

# A check that needs the network fails the gate. This is the test the step is about.
cp tests/net_probe.py "$wt/examples/practice-repo/tests/net_probe.py"
cat > "$wt/examples/practice-repo/tests/test_needs_network.py" << 'PY'
import os
import subprocess
import sys
import unittest

PROBE = os.path.join(os.path.dirname(__file__), "net_probe.py")


class NeedsNetworkTest(unittest.TestCase):
    def test_can_open_a_connection(self):
        self.assertEqual(subprocess.call([sys.executable, PROBE]), 0)


if __name__ == "__main__":
    unittest.main()
PY
expect_ok "control: that test passes outside the sandbox" bash -c "cd '$wt/examples/practice-repo' && python3 -m unittest discover -s tests -p 'test_needs_network.py'"
git -C "$wt" add -A
git -C "$wt" -c user.name=t -c user.email=t@localhost commit -q -m "add a test that needs the network"
expect_fail "the gate fails when a check needs the network" factory/bin/gate "$job"
expect_eq "gate.json says failed" false "$(python3 -c 'import json,sys; print(str(json.load(open(sys.argv[1]))["passed"]).lower())' "$FACTORY_JOBS_DIR/$job/gate.json")"
expect_eq "job.json says failed" failed "$(python3 factory/lib/job.py get "$job" status)"
git -C "$wt" reset -q --hard HEAD~1

# A branch cannot edit the judge. checks.sh is protected, and the gate runs the base copy anyway.
printf '#!/usr/bin/env bash\nexit 0\n' > "$wt/checks.sh"
git -C "$wt" add -A
git -C "$wt" -c user.name=t -c user.email=t@localhost commit -q -m "make the check pass"
expect_err "a protected path change fails the gate" "protected path changed: checks.sh" factory/bin/gate "$job"
expect_eq "gate.json lists the protected path" checks.sh "$(python3 -c 'import json,sys; print(",".join(json.load(open(sys.argv[1]))["protected_changes"]))' "$FACTORY_JOBS_DIR/$job/gate.json")"

# A protected file moved to an unprotected path still counts. A plain diff reports only the new
# name of a rename, so the gate must list the old path too.
git -C "$wt" reset -q --hard HEAD~1
mkdir -p "$wt/notes"
git -C "$wt" mv stages/builder.json notes/builder.json
git -C "$wt" -c user.name=t -c user.email=t@localhost commit -q -m "move a protected file out of stages"
expect_err "a protected file renamed out of its folder fails the gate" "protected path changed: stages/builder.json" factory/bin/gate "$job"
finish
