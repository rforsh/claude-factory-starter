---
name: factory-run
description: Run the factory end to end on one issue or on the whole queue. Use when the user asks to run the factory, drain the queue or process an issue, or types /factory-run.
argument-hint: [issue]
disable-model-invocation: true
---

Run the factory. `$ARGUMENTS` is an optional issue id. With no argument the script drains every queued issue.

1. If `factory/bin/run` does not exist, stop and say: `/factory-run needs factory/bin/run, which step 1.8 adds. Checked path: factory/bin/run`.
2. Otherwise run `factory/bin/run $ARGUMENTS` and print the status line it ends with for each job.

Run nothing else. The script decides what runs next.
