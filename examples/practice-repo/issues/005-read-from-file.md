---
id: "005"
title: Add a command line that reads a file
labels: [factory]
---

Add `textkit/__main__.py` so `python3 -m textkit <path>` prints the word count of the file at `<path>`. A missing path argument or an unreadable file exits non-zero with a message that names the path.

This reads a path a user supplies, so treat it as touching the filesystem.

Touches: a new `textkit/__main__.py` and its tests. Surfaces: filesystem.

Acceptance criteria:
- `python3 -m textkit sample.txt` prints the count.
- A missing file exits with status 2 and names the path.
- Tests cover the success and the missing-file case.
