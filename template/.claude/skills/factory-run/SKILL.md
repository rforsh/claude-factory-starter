---
name: factory-run
description: Run the factory end to end on one issue or drain the whole queue. Use when the user asks to run the factory, drain the queue or process an issue, when a routine or /loop fires to drain the queue, or when /factory-run is typed.
argument-hint: [issue]
---

Run the factory. `$ARGUMENTS` is an optional issue id. With no argument the script drains the queue, which means every labelled issue that has no job yet, up to its own limit.

1. If `factory/bin/run` does not exist, stop and say: `/factory-run needs factory/bin/run, which step 1.8 adds. Checked path: factory/bin/run`.
2. Otherwise run `factory/bin/run $ARGUMENTS` and print the status line it ends with for each job.

Run nothing else. The script decides what runs next, takes a lock so two drains never overlap, and stops at its own caps. Do not retry a job that ended `failed` or `needs-human`. Report it and stop.
