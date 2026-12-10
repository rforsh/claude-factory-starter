# Pattern, risk-routed review

## Problem

Review that is the same for every change is wrong in both directions. A docs fix does not need the strongest model, and a change to permissions needs more than one pair of eyes. A prompt that decides how much review a change gets can decide differently each time, and nobody can audit it.

## The pattern

Rate the risk once, at intake, with a short fixed vocabulary, and let a table turn the rating into reviewers. The code lens always runs, on a model chosen by risk. Each surface the change touches adds its own lens. A rating the table does not hold is an error that prints the valid keys. A review passes only when its first line says so.

## In this repository

`stages/routing.json` is the table. `factory/bin/reviewers` reads `intake.json` and prints one `lens:model` line per reviewer. `factory/bin/stage review` runs one process per lens under the reviewer profile. `tests/test_routing.sh` covers a low, a medium and a high job and the error paths.

## When not to use it

A table is only as good as the rating that feeds it. If intake mislabels a risky change as low, it gets a cheap review. Keep the rating criteria in the intake prompt short and concrete, and look at the surfaces intake names when a job surprises you.
