#!/usr/bin/env python3
"""The only writer of factory/jobs/<job>/job.json.

job.json is the one record shared across stages. It has a fixed field list. The writer
rejects any other key, never changes id or created_at, and replaces the file whole by
writing a temp file and renaming it, so a reader never sees half a record.

Usage:
  job.py new <job> <issue> <source>
  job.py get <job> <field>
  job.py set <job> key=value ...     (value is JSON when it parses, else a string)
  job.py add-cost <job> <usd>
  job.py show <job>
The jobs folder comes from FACTORY_JOBS_DIR.
"""
import json
import os
import sys
import tempfile
import time

FIELDS = ["id", "issue", "source", "stage", "status", "risk", "surfaces", "reviewers",
          "round", "branch", "pr", "cost_usd", "created_at", "updated_at"]
LOCKED = ("id", "created_at")
STATUSES = ("queued", "running", "rejected", "failed", "changes-requested", "escalated",
            "ready", "approved", "needs-human", "merged")
STAGES = ("intake", "spec", "build", "gate", "review", "approve", "merge", "done")


def fail(cmd, msg, path):
    sys.stderr.write("job.py %s: %s. Checked path: %s\n" % (cmd, msg, path))
    sys.exit(1)


def now():
    return time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())


def job_path(cmd, job):
    base = os.environ.get("FACTORY_JOBS_DIR")
    if not base:
        fail(cmd, "FACTORY_JOBS_DIR is not set", "(environment)")
    return os.path.join(base, job, "job.json")


def load(cmd, path):
    try:
        with open(path) as f:
            rec = json.load(f)
    except (OSError, ValueError) as e:
        fail(cmd, "cannot read the job record (%s)" % e, path)
    if sorted(rec) != sorted(FIELDS):
        fail(cmd, "job record fields differ from the fixed list", path)
    return rec


def save(path, rec):
    rec["updated_at"] = now()
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".job.")
    with os.fdopen(fd, "w") as f:
        json.dump(rec, f, indent=2)
        f.write("\n")
    os.replace(tmp, path)


def parse(value):
    try:
        return json.loads(value)
    except ValueError:
        return value


def check_values(cmd, rec, path):
    if rec["status"] not in STATUSES:
        fail(cmd, "status %r is not one of %s" % (rec["status"], ", ".join(STATUSES)), path)
    if rec["stage"] not in STAGES:
        fail(cmd, "stage %r is not one of %s" % (rec["stage"], ", ".join(STAGES)), path)


def main(argv):
    if len(argv) < 3:
        fail("usage", "expected <command> <job> ...", "job.py")
    cmd, job = argv[1], argv[2]
    path = job_path(cmd, job)
    if cmd == "new":
        if len(argv) != 5:
            fail(cmd, "needs <job> <issue> <source>", path)
        if os.path.exists(path):
            fail(cmd, "the job already exists", path)
        rec = {k: None for k in FIELDS}
        rec.update(id=job, issue=argv[3], source=argv[4], stage="intake", status="queued",
                   surfaces=[], reviewers=[], round=0, cost_usd=0.0, created_at=now())
        os.makedirs(os.path.dirname(path), exist_ok=True)
        save(path, rec)
    elif cmd == "get":
        if len(argv) != 4:
            fail(cmd, "needs <job> <field>", path)
        rec = load(cmd, path)
        if argv[3] not in rec:
            fail(cmd, "unknown field %r" % argv[3], path)
        v = rec[argv[3]]
        print(v if isinstance(v, str) else json.dumps(v) if v is not None else "")
    elif cmd == "set":
        rec = load(cmd, path)
        pairs = argv[3:]
        if not pairs:
            fail(cmd, "needs at least one key=value", path)
        for pair in pairs:
            if "=" not in pair:
                fail(cmd, "%r is not key=value" % pair, path)
            key, value = pair.split("=", 1)
            if key not in FIELDS:
                fail(cmd, "unknown field %r (fields: %s)" % (key, ", ".join(FIELDS)), path)
            if key in LOCKED:
                fail(cmd, "%s never changes" % key, path)
            rec[key] = parse(value)
        check_values(cmd, rec, path)
        save(path, rec)
    elif cmd == "add-cost":
        if len(argv) != 4:
            fail(cmd, "needs <job> <usd>", path)
        rec = load(cmd, path)
        try:
            usd = float(argv[3])
        except ValueError:
            fail(cmd, "cost %r is not a number" % argv[3], path)
        if usd < 0:
            fail(cmd, "cost must not be negative", path)
        rec["cost_usd"] = round(float(rec["cost_usd"] or 0) + usd, 6)
        save(path, rec)
    elif cmd == "add-cost-from":
        # Reads total_cost_usd from the stage's --output-format json file and adds it, in one call.
        if len(argv) != 4:
            fail(cmd, "needs <job> <stage-json-file>", path)
        try:
            with open(argv[3]) as f:
                usd = float(json.load(f).get("total_cost_usd", 0))
        except (OSError, ValueError, AttributeError, TypeError) as e:
            fail(cmd, "cannot read a cost from the stage output (%s)" % e, argv[3])
        if usd < 0:
            fail(cmd, "cost must not be negative", argv[3])
        rec = load(cmd, path)
        rec["cost_usd"] = round(float(rec["cost_usd"] or 0) + usd, 6)
        save(path, rec)
    elif cmd == "show":
        print(json.dumps(load(cmd, path), indent=2))
    else:
        fail(cmd, "unknown command", "job.py")


if __name__ == "__main__":
    main(sys.argv)
