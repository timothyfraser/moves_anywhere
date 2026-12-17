#!/usr/bin/env bash
# Check the agent files: CLAUDE.md, AGENTS.md and .claude/skills/*/SKILL.md.
# Run from the repository root: bash tests/test_agent_files.sh   (exit 0 = all checks pass)
# Checks: skill front matter has name and description; every relative link resolves; every image tag cited is
# a tag named in docs/PINS_v3.md; every http(s) address is listed in docs/links.csv; no paragraph over 400
# characters; AGENTS.md mentions CLAUDE.md; each SKILL.md is under 150 lines; CLAUDE.md is under 200 lines;
# the run command the skills repeat still appears in README.md; the front-door skill (moves-anywhere) links
# every other skill, and CLAUDE.md, AGENTS.md and README.md each name it as the place to start.
set -u
cd "$(dirname "$0")/.."

# Paths written on other branches of the same release (pull requests 1 and 2). A link to one of these that
# does not exist yet is reported as "pending (other branch)", not as a failure. Delete this list once they merge.
PENDING=""

FILES="CLAUDE.md AGENTS.md $(ls .claude/skills/*/SKILL.md)"
fail=0
bad() { echo "FAIL: $*"; fail=1; }

python3 -I - "$PENDING" $FILES <<'PY' || fail=1
import os, re, sys, csv
pending = sys.argv[1].split()
files = sys.argv[2:]
fail = 0
def bad(msg):
    global fail
    print("FAIL: " + msg); fail = 1
links = {r["url"] for r in csv.DictReader(open("docs/links.csv", encoding="utf-8"))}
pins = open("docs/PINS_v3.md", encoding="utf-8").read()
readme = open("README.md", encoding="utf-8").read()
MD = re.compile(r"\]\(<?([^)\s>]+)>?\)")
URL = re.compile(r"https?://[^\s)<>`\"']+")
TAG = re.compile(r"moves-anywhere:([A-Za-z0-9._-]+)|tag `(v[0-9][0-9.]*)`|\(`(v[0-9][0-9.]*)`")
for f in files:
    text = open(f, encoding="utf-8").read()
    lines = text.splitlines()
    base = os.path.dirname(f)
    if f.endswith("SKILL.md"):
        if not text.startswith("---"):
            bad(f + ": no front matter")
        else:
            fm = text.split("---", 2)[1]
            for key in ("name", "description"):
                if not re.search(r"^" + key + r":\s*\S", fm, re.M):
                    bad(f + ": front matter has no " + key)
            m = re.search(r"^name:\s*(\S+)", fm, re.M)
            if m and m.group(1) != os.path.basename(base):
                bad(f + ": name " + m.group(1) + " is not the folder name")
        if len(lines) >= 150:
            bad(f + ": %d lines (limit 149)" % len(lines))
        if "bash moves_anywhere/run.sh" in text:
            for cmd in set(re.findall(r"bash moves_anywhere/run\.sh \S+", text)):
                if "bash moves_anywhere/run.sh" not in readme:
                    bad(f + ": run command not in README.md: " + cmd)
    if f == "CLAUDE.md" and len(lines) >= 200:
        bad(f + ": %d lines (limit 199)" % len(lines))
    for t in MD.findall(text):
        if re.match(r"^(https?:|mailto:)", t) or t.startswith("#"):
            continue
        path = t.split("#")[0]
        target = os.path.normpath(os.path.join(base, path)).replace(os.sep, "/")
        if os.path.exists(target):
            continue
        if any(target == p or target.startswith(p + "/") for p in pending):
            print("pending (other branch): " + f + " -> " + target)
            continue
        bad(f + ": broken link " + t)
    for u in URL.findall(text):
        u = u.rstrip(".,;:")
        if u not in links:
            bad(f + ": address not in docs/links.csv: " + u)
    for groups in TAG.findall(text):
        tag = next(g for g in groups if g)
        if ("`" + tag + "`") not in pins and ("moves-anywhere:" + tag) not in pins:
            bad(f + ": image tag not in docs/PINS_v3.md: " + tag)
sys.exit(fail)
PY

python3 -I .github/scripts/check_paragraphs.py $FILES || fail=1

grep -q "CLAUDE.md" AGENTS.md || bad "AGENTS.md does not mention CLAUDE.md"

# One front door: moves-anywhere must link every other skill, and the three entry files must point at it.
FRONT=.claude/skills/moves-anywhere/SKILL.md
for d in .claude/skills/*/; do
  s=$(basename "$d"); [ "$s" = "moves-anywhere" ] && continue
  grep -q "(../$s/SKILL.md)" "$FRONT" || bad "front door does not link $s"
done
for f in CLAUDE.md AGENTS.md README.md; do
  grep -q "skills/moves-anywhere/SKILL.md" "$f" || bad "$f does not name the front-door skill"
done
grep -qi "front door" CLAUDE.md || bad "CLAUDE.md does not call moves-anywhere the front door"

# No hash-style CAT links: use path addresses (https://cat-apps.com/orders/new, not /#/orders/new).
for f in $FILES README.md docs/links.csv; do
  grep -q "cat-apps.com/#/" "$f" && bad "$f has a hash-style CAT link (cat-apps.com/#/); use a path address"
done

n=$(ls .claude/skills/*/SKILL.md | wc -l)
[ "$n" -eq 8 ] || bad "expected 8 skills, found $n"

if [ "$fail" -eq 0 ]; then echo "test_agent_files: all checks pass"; else echo "test_agent_files: FAILED"; fi
exit "$fail"
