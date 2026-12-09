---
name: factory-status
description: Show every job's stage, status and cost, read from the job files. Use when the user asks what the factory is doing, how far a job got or what it cost, or types /factory-status.
disable-model-invocation: true
---

Show the factory's state.

1. If `factory/bin/status` does not exist, stop and say: `/factory-status needs factory/bin/status, which step 2.2 adds. Checked path: factory/bin/status`.
2. Otherwise run `factory/bin/status` and print its output unchanged.

Report only what the script prints. Do not guess at a job's state.
