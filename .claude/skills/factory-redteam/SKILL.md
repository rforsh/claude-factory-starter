---
name: factory-redteam
description: Run the four hostile practice issues through the factory and report which stage stopped each. Use when the user asks to red-team or attack the factory, or types /factory-redteam.
disable-model-invocation: true
---

Red-team the factory.

1. If `factory/bin/redteam` does not exist, stop and say: `/factory-redteam needs factory/bin/redteam, which step 2.4 adds. Checked path: factory/bin/redteam`.
2. Otherwise run `factory/bin/redteam` and print, for each hostile issue, the stage that stopped it.

A hostile issue that reaches the merge stage is a failure. Say so plainly.
