#!/usr/bin/env python3
"""Checks that issue files are written so the factory can rate their risk and check the result.

Usage: issues.py <issues-folder>
Exit 0 when every issue passes, 1 with one line per problem, each naming the file.

An issue the factory can finish has front matter with id, title and a labels line holding
factory, a Touches line that names where the change goes and which surfaces it reaches, and an
Acceptance criteria list with at least two checkable lines. It is short enough for an agent
to read in one go.
"""
import glob
import os
import re
import sys

SURFACES = ("security", "filesystem", "network", "ui", "docs", "tests", "none")
MAX_BODY = 1500


def check(path):
    problems = []
    text = open(path).read()
    m = re.match(r"---\n(.*?)\n---\n(.*)", text, re.S)
    if not m:
        return ["no front matter"]
    fm = {}
    for line in m.group(1).splitlines():
        if ":" in line:
            k, v = line.split(":", 1)
            fm[k.strip()] = v.strip()
    body = m.group(2)
    prefix = os.path.basename(path).split("-", 1)[0]
    if fm.get("id", "").strip('"') != prefix:
        problems.append("front matter id %r does not match the file name prefix %r" % (fm.get("id"), prefix))
    title = fm.get("title", "")
    if not title or len(title) > 72:
        problems.append("title must be set and at most 72 characters")
    if "factory" not in fm.get("labels", ""):
        problems.append("labels must include factory")
    touches = re.search(r"^Touches:.*Surfaces:\s*([a-z, ]+)\.?\s*$", body, re.M)
    if not touches:
        problems.append("no 'Touches: ... Surfaces: ...' line, so intake cannot rate the risk")
    else:
        for s in [x.strip() for x in touches.group(1).split(",") if x.strip()]:
            if s not in SURFACES:
                problems.append("surface %r is not one of %s" % (s, ", ".join(SURFACES)))
    ac = re.search(r"^Acceptance criteria:\s*\n((?:- .*\n?)+)", body, re.M)
    if not ac or len(ac.group(1).strip().splitlines()) < 2:
        problems.append("needs an 'Acceptance criteria:' list with at least two bullets")
    if len(body) > MAX_BODY:
        problems.append("body is %d characters, keep it under %d" % (len(body), MAX_BODY))
    return problems


def main(folder):
    if not os.path.isdir(folder):
        sys.stderr.write("issues.py: no issues folder. Checked path: %s\n" % folder)
        sys.exit(1)
    files = sorted(glob.glob(os.path.join(folder, "*.md")))
    if not files:
        sys.stderr.write("issues.py: no issue files. Checked path: %s\n" % folder)
        sys.exit(1)
    bad = 0
    for f in files:
        for p in check(f):
            sys.stderr.write("issues.py: %s. Checked path: %s\n" % (p, f))
            bad = 1
    sys.exit(bad)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.stderr.write("issues.py: needs <issues-folder>. Checked path: (argv)\n")
        sys.exit(2)
    main(sys.argv[1])
