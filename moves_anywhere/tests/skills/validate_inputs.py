"""Check a prepared MOVES Anywhere inputs folder for a T2 skill-test task.

Run with:  python -I moves_anywhere/tests/skills/validate_inputs.py FOLDER --geoid 36109 --year 2025 --level county [--mode inv]
Self-test: python -I moves_anywhere/tests/skills/validate_inputs.py --self-test

Checks: parameters.json exists and parses; geoid, year, level (and mode, if given) match the task;
a county folder has rs_custom.xml; a project folder has link.csv or a place in parameters.json;
every CSV header contains the required_columns of docs/input_tables.csv (extra optional columns are fine;
a table with no required_columns row falls back to the full templates/<scale>/<table>.csv header). Exit 0 when all pass, 1 with one reason per line otherwise.
"""
import argparse
import csv
import json
import os
import re
import sys

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))


def template_columns(scale):
    cols = {}
    with open(os.path.join(REPO, "docs", "input_tables.csv"), newline="") as f:
        for row in csv.DictReader(f):
            if row["scale"] in (scale, "both") and row["required_columns"].strip():
                cols[row["table"].lower()] = re.sub(r"\([^)]*\)", "", row["required_columns"]).split()  # drop "(... optional)" groups
    tdir = os.path.join(REPO, "templates", scale)
    if os.path.isdir(tdir):
        for name in os.listdir(tdir):
            if name.endswith(".csv"):
                if name[:-4].lower() in cols:
                    continue  # required_columns from input_tables.csv wins
                with open(os.path.join(tdir, name), newline="") as f:
                    cols[name[:-4].lower()] = next(csv.reader(f))
    return cols


def validate(folder, geoid, year, level, mode=None):
    reasons = []
    pj = os.path.join(folder, "parameters.json")
    if not os.path.isfile(pj):
        return ["parameters.json missing"]
    try:
        with open(pj) as f:
            p = json.load(f)
    except ValueError as e:
        return ["parameters.json does not parse: %s" % e]
    if str(p.get("geoid")) != str(geoid):
        reasons.append("geoid is %r, task wants %s" % (p.get("geoid"), geoid))
    if str(p.get("year")) != str(year):
        reasons.append("year is %r, task wants %s" % (p.get("year"), year))
    if p.get("level") != level:
        reasons.append("level is %r, task wants %s" % (p.get("level"), level))
    if mode is not None:
        got = p.get("mode", "inv")
        norm = {"rate": "rates"}
        if norm.get(got, got) != norm.get(mode, mode):
            reasons.append("mode is %r, task wants %s" % (got, mode))
    if level == "county" and not os.path.isfile(os.path.join(folder, "rs_custom.xml")):
        reasons.append("rs_custom.xml missing (a county run needs its run file)")
    if level == "project" and not (os.path.isfile(os.path.join(folder, "link.csv")) or p.get("place")):
        reasons.append("project folder has neither link.csv nor a place in parameters.json")
    scale = "project" if level == "project" else "county"
    cols = template_columns(scale)
    for name in sorted(os.listdir(folder)):
        if not name.lower().endswith(".csv"):
            continue
        table = name[:-4].lower()
        if table not in cols:
            reasons.append("%s: no template or input_tables.csv row for a %s run" % (name, scale))
            continue
        with open(os.path.join(folder, name), newline="") as f:
            header = next(csv.reader(f), [])
        missing = [c for c in cols[table] if c not in [h.strip() for h in header]]
        if missing:
            reasons.append("%s: missing required columns %s (header %s)" % (name, missing, header))
    return reasons


def self_test():
    ok = True
    cases = [
        ("examples/county_tompkins_ny_2025/inputs", "36109", 2025, "county", "inv", True),
        # offnetworklink.csv has 3 of 5 template columns; the optional ones are absent, required ones present.
        ("examples/project_own_links_tompkins_ny_2022/inputs", "36109", 2022, "project", None, True),
        ("examples/county_tompkins_ny_2025/inputs", "36047", 2025, "county", None, False),
        ("examples/county_tompkins_ny_2025/inputs", "36109", 2030, "county", None, False),
    ]
    for folder, geoid, year, level, mode, expect in cases:
        r = validate(os.path.join(REPO, folder), geoid, year, level, mode)
        passed = (not r) == expect
        ok = ok and passed
        print("%s %s geoid=%s year=%s -> %s" % ("ok  " if passed else "FAIL", folder, geoid, year, r or "pass"))
    return 0 if ok else 1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("folder", nargs="?")
    ap.add_argument("--geoid")
    ap.add_argument("--year")
    ap.add_argument("--level", choices=["county", "project"])
    ap.add_argument("--mode")
    ap.add_argument("--self-test", action="store_true")
    a = ap.parse_args()
    if a.self_test:
        return self_test()
    if not (a.folder and a.geoid and a.year and a.level):
        ap.error("FOLDER, --geoid, --year and --level are required")
    r = validate(a.folder, a.geoid, a.year, a.level, a.mode)
    for line in r:
        print("FAIL " + line)
    if not r:
        print("PASS " + a.folder)
    return 1 if r else 0


if __name__ == "__main__":
    sys.exit(main())
