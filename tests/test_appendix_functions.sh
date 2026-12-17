#!/usr/bin/env bash
# Check that every file and function the NEI appendix cites exists under moves_anywhere/.
# Run from the repository root: bash tests/test_appendix_functions.sh   (exit 0 = all found)
set -u
cd "$(dirname "$0")/.."
APPX=docs/APPENDIX_NEI_ACTIVITY_RULES.md

# Planned in tasks G2/G3 (the appendix calls them new). Remove each name once the file or function exists.
PLANNED="get_hotelling adapt_hotellinghoursperday.R 02_build_hotelling.R adapt_user_tables.R nei_hotelling.rds"

python3 -I - "$APPX" $PLANNED <<'PY'
import re, sys, os, glob
appx, planned = sys.argv[1], set(sys.argv[2:])
text = open(appx, encoding="utf-8").read()
roots = ["moves_anywhere/scripts", "moves_anywhere/dev"]
files = {}
for r in roots:
    for p in glob.glob(r + "/**/*", recursive=True):
        if os.path.isfile(p): files.setdefault(os.path.basename(p), []).append(p)
src = ""
for r in roots:
    for p in glob.glob(r + "/**/*.R", recursive=True):
        src += open(p, encoding="utf-8", errors="replace").read() + "\n"
fail = 0
# file names cited as `name.R` / `name.R:123` / `name.rds`
cited = set(re.findall(r"`([A-Za-z0-9_]+\.(?:R|rds))(?::[0-9,\- ]+)?`", text))
cited |= set(re.findall(r"\b(adapt_[A-Za-z0-9_]+\.R)\b", text))
for f in sorted(cited):
    if f in planned: print("planned: " + f); continue
    if f not in files: print("FAIL: file not found: " + f); fail = 1
# functions cited as `name()` or get_xxx names
funcs = set(re.findall(r"`([A-Za-z_][A-Za-z0-9_.]*)\(\)`", text))
funcs |= set(re.findall(r"\b(get_(?:vmt|vehicles|hotelling)[0-9]?)\b", text))
for fn in sorted(funcs):
    if fn in planned: print("planned: " + fn); continue
    if not re.search(r"(^|\n)\s*" + re.escape(fn) + r"\s*(=|<-)\s*function", src):
        print("FAIL: function not defined: " + fn); fail = 1
# file.R:line citations must be within the file
for f, a in re.findall(r"`([A-Za-z0-9_]+\.R):([0-9]+)", text):
    if f in files:
        n = sum(1 for _ in open(files[f][0], encoding="utf-8", errors="replace"))
        if int(a) > n: print("FAIL: %s:%s beyond %d lines" % (f, a, n)); fail = 1
print("appendix functions: " + ("FAIL" if fail else "ok (%d files, %d functions checked)" % (len(cited), len(funcs))))
sys.exit(fail)
PY
