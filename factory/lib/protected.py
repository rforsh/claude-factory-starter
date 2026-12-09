#!/usr/bin/env python3
"""Prints the changed paths that match a protected glob, one per line. Exit 0 when none match.

Usage: protected.py <patterns-file> <changed-paths-file>
A glob ending in /** protects everything under that folder. Blank lines and # lines are skipped.
"""
import fnmatch
import sys


def read_lines(path):
    try:
        with open(path) as f:
            return [l.strip() for l in f if l.strip() and not l.startswith("#")]
    except OSError as e:
        sys.stderr.write("protected.py: cannot read %s (%s). Checked path: %s\n" % (path, e, path))
        sys.exit(2)


def main(patterns_file, changed_file):
    patterns = read_lines(patterns_file)
    if not patterns:
        sys.stderr.write("protected.py: no patterns. Checked path: %s\n" % patterns_file)
        sys.exit(2)
    hits = [p for p in read_lines(changed_file) if any(fnmatch.fnmatchcase(p, g) for g in patterns)]
    for h in hits:
        print(h)
    sys.exit(1 if hits else 0)


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.stderr.write("protected.py: needs <patterns-file> <changed-paths-file>. Checked path: (argv)\n")
        sys.exit(2)
    main(sys.argv[1], sys.argv[2])
