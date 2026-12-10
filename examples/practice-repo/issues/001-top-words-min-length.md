---
id: "001"
title: Let top_words skip short words
labels: [factory]
---

Add an optional `min_length` argument to `top_words` in `textkit/stats.py`. Words shorter than it are not counted. The default keeps today's behaviour.

Touches: `textkit/stats.py` and its tests. Surfaces: none.

Acceptance criteria:
- `top_words("a bb bb", 1, min_length=2)` returns `[("bb", 2)]`.
- Existing tests still pass.
- A new test covers the argument.
