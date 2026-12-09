---
name: factory-gate
description: Run the checks gate for one job under the sandbox with no network. Use when the user asks whether a job passes, to run the gate, or types /factory-gate with a job.
argument-hint: <job>
disable-model-invocation: true
---

Run the gate for the job named in `$ARGUMENTS`.

1. If `$ARGUMENTS` is empty, stop and say: `/factory-gate needs a job, for example /factory-gate job-001`.
2. If `factory/bin/gate` does not exist, stop and say: `/factory-gate needs factory/bin/gate, which step 1.6 adds. Checked path: factory/bin/gate`.
3. Otherwise run `factory/bin/gate <job>` and print the path of the `gate.json` it wrote and whether it passed.

Run nothing else. The gate is a script with no model in it.
