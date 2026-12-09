---
id: "002"
title: truncate adds an ellipsis to text that already fits
labels: [factory]
---

`truncate("abc", 10)` returns `"abc..."`. It should return `"abc"` because nothing was cut.

Touches: `textkit/stats.py` and its tests. Surfaces: none.

Acceptance criteria:
- Text no longer than the limit comes back unchanged.
- Longer text still ends with `...`.
- Tests cover both cases.
