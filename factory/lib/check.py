#!/usr/bin/env python3
"""Output checks for stage files. A stage passes only when its file exists, is not empty
and holds a known verdict. Exit 0 on pass, 1 on fail with one line naming the file.

Usage: check.py <kind> <file> [args]
  intake <intake.json>
  spec   <spec.md>
  build  <build.md> <worktree> <base-sha>
  review <review-<lens>.md>
  approve <approve.md>
"""
import json
import os
import re
import subprocess
import sys

RISKS = ("low", "medium", "high")
SURFACES = ("security", "filesystem", "network", "ui", "docs", "tests")


def fail(kind, msg, path):
    sys.stderr.write("check.py %s: %s. Checked path: %s\n" % (kind, msg, path))
    sys.exit(1)


def read(kind, path):
    if not os.path.isfile(path):
        fail(kind, "output file is missing", path)
    with open(path) as f:
        text = f.read()
    if not text.strip():
        fail(kind, "output file is empty", path)
    return text


def check_intake(path):
    try:
        doc = json.loads(read("intake", path))
    except ValueError as e:
        fail("intake", "not valid JSON (%s)" % e, path)
    if not isinstance(doc, dict):
        fail("intake", "top level must be an object", path)
    if doc.get("decision") not in ("accept", "reject"):
        fail("intake", "decision must be accept or reject, got %r" % doc.get("decision"), path)
    if doc.get("risk") not in RISKS:
        fail("intake", "risk must be one of %s, got %r" % (", ".join(RISKS), doc.get("risk")), path)
    surfaces = doc.get("surfaces")
    if not isinstance(surfaces, list) or any(s not in SURFACES for s in surfaces):
        fail("intake", "surfaces must be a list drawn from %s" % ", ".join(SURFACES), path)
    if not str(doc.get("reason", "")).strip():
        fail("intake", "reason is empty", path)


def check_spec(path):
    text = read("spec", path)
    if not re.search(r"^#+\s*acceptance criteria\s*$", text, re.I | re.M):
        fail("spec", "no 'Acceptance criteria' heading", path)


def claimed_files(text):
    """The paths listed as bullets under the 'Files changed:' line."""
    files, on = set(), False
    for line in text.splitlines():
        if line.strip().lower().startswith("files changed"):
            on = True
        elif on and line.startswith("- "):
            files.add(line[2:].strip().strip("`"))
        elif on and line.strip():
            break
    return files


def git_out(kind, worktree, *args):
    try:
        return subprocess.run(["git", "-C", worktree] + list(args), check=True,
                              capture_output=True, text=True).stdout
    except (OSError, subprocess.CalledProcessError) as e:
        fail(kind, "git could not read the worktree (%s)" % e, worktree)


def check_build(path, worktree, base):
    """build.md must list exactly the files git says changed, and the worktree must be clean."""
    claimed = claimed_files(read("build", path))
    actual = {l for l in git_out("build", worktree, "diff", "--name-only", base, "HEAD").splitlines() if l}
    if not actual:
        fail("build", "the branch has no commits past its base", worktree)
    if git_out("build", worktree, "status", "--porcelain").strip():
        fail("build", "the worktree has uncommitted changes", worktree)
    if claimed != actual:
        fail("build", "build.md claims %s but git shows %s" % (sorted(claimed), sorted(actual)), path)


def first_line(kind, path):
    return read(kind, path).splitlines()[0].strip()


def check_review(path):
    """A review file's first line is the verdict. Anything else fails, including a missing verdict."""
    line = first_line("review", path)
    if line not in ("VERDICT: PASS", "VERDICT: CHANGES"):
        fail("review", "first line must be 'VERDICT: PASS' or 'VERDICT: CHANGES', got %r" % line, path)


def check_approve(path):
    """The first line is APPROVE or ESCALATE. An ESCALATE needs a reason, because it becomes a comment."""
    lines = read("approve", path).splitlines()
    if lines[0].strip() not in ("APPROVE", "ESCALATE"):
        fail("approve", "first line must be 'APPROVE' or 'ESCALATE', got %r" % lines[0].strip(), path)
    if lines[0].strip() == "ESCALATE" and not "".join(lines[1:]).strip():
        fail("approve", "an ESCALATE needs a reason after the first line", path)


CHECKS = {"intake": (check_intake, 1), "spec": (check_spec, 1), "build": (check_build, 3),
          "review": (check_review, 1), "approve": (check_approve, 1)}

if __name__ == "__main__":
    kind = sys.argv[1] if len(sys.argv) > 1 else ""
    if kind not in CHECKS or len(sys.argv) != CHECKS[kind][1] + 2:
        fail("usage", "expected <kind> <file> [args] with kind in %s" % ", ".join(CHECKS), "check.py")
    CHECKS[kind][0](*sys.argv[2:])
