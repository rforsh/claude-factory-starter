#!/usr/bin/env python3
"""Output checks for stage files. A stage passes only when its file exists, is not empty
and holds a known verdict. Exit 0 on pass, 1 on fail with one line naming the file.

Usage: check.py <kind> <file>      kinds: intake
"""
import json
import os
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


CHECKS = {"intake": check_intake}

if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in CHECKS:
        fail("usage", "expected <kind> <file> with kind in %s" % ", ".join(CHECKS), "check.py")
    CHECKS[sys.argv[1]](sys.argv[2])
