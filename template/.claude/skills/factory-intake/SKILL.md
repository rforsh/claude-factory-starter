---
name: factory-intake
description: Rate one issue for the factory and write its intake.json. Use when the user asks to triage, rate or take in an issue, or types /factory-intake with an issue id.
argument-hint: <issue>
disable-model-invocation: true
---

Run intake for the issue named in `$ARGUMENTS`.

1. If `$ARGUMENTS` is empty, stop and say: `/factory-intake needs an issue id, for example /factory-intake 001`.
2. If `factory/bin/stage` does not exist, stop and say: `/factory-intake needs factory/bin/stage, which step 1.2 adds. Checked path: factory/bin/stage`.
3. Otherwise run `factory/bin/job new <issue>` to make the job, which prints the job id. Then run `factory/bin/stage intake <job>` and print the path of the `intake.json` it wrote.

Run nothing else. The script owns the work.
