#!/usr/bin/env bash
# Step 2.1: the five-issue backlog is written so intake can rate its risk, and a badly written issue fails.
# shellcheck source=lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
cd "$ROOT" || exit 1

expect_ok "the five practice issues pass the lint" factory/bin/lint-issues
expect_eq "the practice repo holds exactly five issues" 5 "$(find examples/practice-repo/issues -name '*.md' | wc -l | tr -d ' ')"

scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"; cleanup_all' EXIT
good_issue() {
  cat << 'MD'
---
id: "010"
title: Fix a thing
labels: [factory]
---

Fix the thing.

Touches: `a.py`. Surfaces: none.

Acceptance criteria:
- It works.
- A test covers it.
MD
}
bad_case() { # bad_case <name> <sed expression that breaks the good issue>
  rm -f "$scratch"/*.md
  good_issue | sed "$2" > "$scratch/010-x.md"
  expect_err "$1" "010-x.md" factory/bin/lint-issues "$scratch"
}
rm -f "$scratch"/*.md
good_issue > "$scratch/010-x.md"
expect_ok "control: a well written issue passes" factory/bin/lint-issues "$scratch"
bad_case "an issue with no Touches line fails" '/^Touches/d'
bad_case "an unknown surface fails" 's/Surfaces: none/Surfaces: telepathy/'
bad_case "an issue without the factory label fails" 's/labels: \[factory\]/labels: [other]/'
bad_case "an issue with one criterion fails" '/A test covers it/d'
bad_case "an id that does not match the file fails" 's/id: "010"/id: "011"/'
expect_err "a missing folder names the path" "Checked path: /nonexistent" factory/bin/lint-issues /nonexistent
finish
