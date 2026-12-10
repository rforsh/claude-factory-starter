---
id: "003"
title: Add a reading_time helper
labels: [factory]
---

Add `reading_time(text, wpm=200)` to `textkit/stats.py`. It returns whole minutes, rounded up, and never less than 1 for non-empty text. Empty text returns 0.

Touches: `textkit/stats.py` and its tests. Surfaces: none.

Acceptance criteria:
- 200 words at the default speed returns 1, and 201 words returns 2.
- A `wpm` below 1 raises `ValueError` with a message naming the function.
- Tests cover each case.
