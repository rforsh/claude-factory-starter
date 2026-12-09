#!/usr/bin/env python3
"""Checks every settings profile under stages/ against the rule for its kind.

A profile that loosens a rule fails here, so verify.sh catches it before a stage runs.
Usage: profiles.py <repo-root>     Exit 0 when every profile holds, 1 with one line per breach.
"""
import glob
import json
import os
import sys

MODEL = ("intake", "reviewer", "builder")
NO_SHELL = ("intake", "reviewer")
HARD_DENY = ("Bash(git push *)", "Bash(git * push *)", "Bash(gh pr merge *)", "Read(./.env)", "Read(./.env.*)")


def check_model(name, p, errs, path):
    perms, sb = p.get("permissions", {}), p.get("sandbox", {})
    if perms.get("defaultMode") != "dontAsk":
        errs.append("%s: permissions.defaultMode must be dontAsk" % path)
    for rule in HARD_DENY:
        if rule not in perms.get("deny", []):
            errs.append("%s: deny rule %s missing" % (path, rule))
    if sb.get("enabled") is not True:
        errs.append("%s: sandbox.enabled must be true" % path)
    if sb.get("allowUnsandboxedCommands") is not False:
        errs.append("%s: sandbox.allowUnsandboxedCommands must be false" % path)
    domains = sb.get("network", {}).get("allowedDomains")
    if not isinstance(domains, list) or "*" in domains:
        errs.append("%s: sandbox.network.allowedDomains must be a list with no wildcard" % path)
    if name in NO_SHELL:
        if "Bash" not in perms.get("deny", []):
            errs.append("%s: %s must deny Bash" % (path, name))
        if any(a == "Bash" or a.startswith("Bash(") for a in perms.get("allow", [])):
            errs.append("%s: %s must not allow any Bash rule" % (path, name))
        if domains:
            errs.append("%s: %s must have no network domains" % (path, name))
    if name == "builder" and "Bash(gh *)" not in perms.get("deny", []):
        errs.append("%s: builder must deny Bash(gh *), the script owns gh" % path)


def check_gate(p, errs, path):
    domains = p.get("network", {}).get("allowedDomains")
    if domains != []:
        errs.append("%s: the gate profile must set network.allowedDomains to []" % path)
    if "allowWrite" not in p.get("filesystem", {}):
        errs.append("%s: filesystem.allowWrite missing" % path)


def check_routing(p, errs, path):
    risks = ("low", "medium", "high")
    surfaces = ("security", "filesystem", "network", "ui", "docs", "tests")
    code, surf = p.get("code"), p.get("surfaces")
    if not isinstance(code, dict) or sorted(code) != sorted(risks):
        errs.append("%s: 'code' must name a model for each of %s" % (path, ", ".join(risks)))
    if not isinstance(surf, dict) or sorted(surf) != sorted(surfaces):
        errs.append("%s: 'surfaces' must name a model for each of %s" % (path, ", ".join(surfaces)))
    for group in (code, surf):
        for key, model in (group or {}).items():
            if model not in ("haiku", "sonnet", "opus"):
                errs.append("%s: %s routes to %r, which is not haiku, sonnet or opus" % (path, key, model))


def main(root):
    errs = []
    for path in sorted(glob.glob(os.path.join(root, "stages", "*.json"))):
        name = os.path.basename(path)[:-5]
        try:
            with open(path) as f:
                p = json.load(f)
        except (OSError, ValueError) as e:
            errs.append("%s: cannot read profile (%s)" % (path, e))
            continue
        if name in MODEL:
            check_model(name, p, errs, path)
        elif name == "gate-srt":
            check_gate(p, errs, path)
        elif name == "routing":
            check_routing(p, errs, path)
    for e in errs:
        sys.stderr.write("profiles.py: FAIL %s\n" % e)
    sys.exit(1 if errs else 0)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.stderr.write("profiles.py: needs <repo-root>. Checked path: (argv)\n")
        sys.exit(2)
    main(sys.argv[1])
