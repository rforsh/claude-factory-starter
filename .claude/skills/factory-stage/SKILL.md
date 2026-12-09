---
name: factory-stage
description: Run one named stage of the factory for one job. Use when the user asks to rerun or run a single stage such as spec, build or review, or types /factory-stage with a stage and a job.
argument-hint: <stage> <job>
disable-model-invocation: true
---

Run one stage for the job named in `$ARGUMENTS`.

1. If `$ARGUMENTS` does not hold both a stage and a job, stop and say: `/factory-stage needs a stage and a job, for example /factory-stage spec job-001`.
2. If `factory/bin/stage` does not exist, stop and say: `/factory-stage needs factory/bin/stage, which step 1.2 adds. Checked path: factory/bin/stage`.
3. Otherwise run `factory/bin/stage <stage> <job>` and print the output file path it reports.

Run nothing else. The script owns the work.
