#!/usr/bin/env python3
"""Turns one risk rating and a surface list into the set of review lenses, from a table.

Usage: routing.py <routing.json> <intake.json>
Prints one "<lens>:<model>" line per reviewer. The code lens always runs, with the model the
table names for the risk. Each surface adds its own lens. A risk or surface the table does not
hold exits 1 and prints the valid keys. No model decides this.
"""
import json
import sys


def fail(msg, path):
    sys.stderr.write("routing.py: %s. Checked path: %s\n" % (msg, path))
    sys.exit(1)


def load(path):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError) as e:
        fail("cannot read (%s)" % e, path)


def main(routing_path, intake_path):
    table, intake = load(routing_path), load(intake_path)
    for key in ("code", "surfaces"):
        if not isinstance(table.get(key), dict) or not table[key]:
            fail("the table needs a non-empty '%s' object" % key, routing_path)
    risk, surfaces = intake.get("risk"), intake.get("surfaces")
    if risk not in table["code"]:
        fail("risk %r is not in the table, valid risks are: %s" % (risk, ", ".join(table["code"])), intake_path)
    if not isinstance(surfaces, list):
        fail("surfaces must be a list", intake_path)
    for s in surfaces:
        if s not in table["surfaces"]:
            fail("surface %r is not in the table, valid surfaces are: %s" % (s, ", ".join(table["surfaces"])), intake_path)
    print("code:%s" % table["code"][risk])
    for s in sorted(set(surfaces)):
        print("%s:%s" % (s, table["surfaces"][s]))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        fail("needs <routing.json> <intake.json>", "(argv)")
    main(sys.argv[1], sys.argv[2])
