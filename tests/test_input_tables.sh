#!/usr/bin/env bash
# Checks docs/input_tables.csv against the code that decides what a user's file does.
#   - every table an adapter handles (task_adapt.R) or the importer loads (importer.R) has a row
#   - every row names such a table
#   - user_file_used is derived, not trusted:
#       yes          the table has an adapter AND an importer slot, and the adapter keeps the user's file
#       no: dropped  adapter and slot exist, but the adapter calls import_table with save = FALSE
#       no: ignored  no adapter, or no importer slot
#   - adapter_file names the file that defines the adapter (importer.R when there is none)
# Usage: bash tests/test_input_tables.sh [path/to/input_tables.csv]
# Exit 0 on success, 1 on any mismatch (the missing or wrong names are printed).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CSV="${1:-$ROOT/docs/input_tables.csv}"
PY="$(command -v python3 || command -v python)"
"$PY" -I - "$ROOT" "$CSV" <<'EOF'
import csv, re, sys, os, glob

root, csv_path = sys.argv[1], sys.argv[2]
scripts = os.path.join(root, "moves_anywhere", "scripts")
read = lambda p: open(os.path.join(scripts, p), encoding="utf-8").read()

# comments are not calls (task_adapt.R keeps the old adapt_vmt call as a comment)
task = chr(10).join(l for l in read("task_adapt.R").splitlines() if not l.lstrip().startswith("#"))
importer = read("importer.R")

# Importer slots: every "_<table>.csv" it looks for
slots = set(re.findall(r'"_([a-z0-9]+)\.csv"', importer))

# Which file defines each adapter function, and its text
defs, body = {}, {}
for path in sorted(glob.glob(os.path.join(scripts, "adapt_*.R"))):
    name = os.path.basename(path)
    text = open(path, encoding="utf-8").read()
    parts = re.split(r'(?m)^(adapt_\w+)\s*=\s*function', text)
    for i in range(1, len(parts), 2):
        defs[parts[i]] = name
        body[parts[i]] = parts[i + 1]

# Tables handled by each adapter call in task_adapt.R
calls = [c for c in re.findall(r'\b(adapt_\w+)\(', task) if c in defs and c != "adapt_projectage"]
tables, adapter_of, dropped = set(), {}, set()
for fn in dict.fromkeys(calls):
    if fn == "adapt_ids":
        ts = re.findall(r'table = "(\w+)"', read("adapt_ids.R"))
    elif fn == "adapt_vmt2":
        ts = re.findall(r'"(\w+)"', re.search(r'items = c\((.*?)\)', body[fn], re.S).group(1))
    elif fn == "adapt_sourcetypeyear2":
        ts = ["sourcetypeyear"]
    else:
        ts = [] if fn == "adapt_user_tables" else [fn[len("adapt_"):]]
    for t in ts:
        tables.add(t)
        adapter_of[t] = defs[fn]
        # a table is "dropped" when the adapter loads the user's file with save = FALSE
        if fn != "adapt_ids" and re.search(r'adapt = FALSE, save = FALSE', body[fn]):
            dropped.add(t)

# adapt_user_tables reads the tables listed in its user_tables vector (one generic adapter, called once)
if "adapt_user_tables" in calls:
    ut = re.search(r'(?m)^user_tables\s*=\s*c\((.*?)\)', read("adapt_user_tables.R"), re.S)
    for t in re.findall(r'"(\w+)"', ut.group(1)):
        tables.add(t)
        adapter_of[t] = "adapt_user_tables.R"

# adapt_projectage is not an input table; it is not in `calls`' table set by design
known = tables | slots

rows = list(csv.DictReader(open(csv_path, encoding="utf-8", newline="")))
cols = ["table", "scale", "user_file_used", "filled_from_when_absent", "required_columns",
        "fractions_sum_to_one_by", "adapter_file", "guide_anchor"]
errors = []
if not rows or list(rows[0].keys()) not in (cols, cols + ["when_it_changes_results"]):
    errors.append("header must be: " + ",".join(cols))
else:
    names = [r["table"] for r in rows]
    for t in sorted(set(n for n in names if names.count(n) > 1)):
        errors.append("row repeated: " + t)
    for t in sorted(known - set(names)):
        errors.append("no row for table found in the code: " + t)
    for t in sorted(set(names) - known):
        errors.append("row names a table not found in task_adapt.R or importer.R: " + t)
    for r in rows:
        t = r["table"]
        if t not in known:
            continue
        if t in tables and t in slots:
            want = "no: dropped" if t in dropped else "yes"
        else:
            want = "no: ignored"
        got = r["user_file_used"]
        if want == "no: ignored" and got.startswith("no: built by the image"):
            got = want
        if got != want:
            errors.append("%s: user_file_used is '%s' but the code says '%s'" % (t, r["user_file_used"], want))
        want_file = adapter_of.get(t, "importer.R")
        if r["adapter_file"] != want_file:
            errors.append("%s: adapter_file is '%s' but the code says '%s'" % (t, r["adapter_file"], want_file))
        if r["scale"] not in ("county", "rate", "project"):
            errors.append("%s: scale '%s' is not county, rate or project" % (t, r["scale"]))
        if not r["filled_from_when_absent"].strip():
            errors.append("%s: filled_from_when_absent is empty" % t)
        if r["user_file_used"] in ("yes",) and not r["required_columns"].strip():
            errors.append("%s: a used table needs required_columns" % t)

if errors:
    print("FAIL input_tables.csv does not match the code:")
    for e in errors:
        print("  " + e)
    sys.exit(1)
print("PASS input_tables.csv: %d rows match task_adapt.R and importer.R" % len(rows))
EOF
