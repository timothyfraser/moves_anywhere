#!/usr/bin/env bash
# Static checks for examples/ (and, with --real, a rerun of one example).
#   bash tests/test_examples.sh                    static checks, from the repository root
#   bash tests/test_examples.sh --real <folder>    copy <folder>/inputs, run run.sh with the pinned image,
#                                                  compare recomputed sums with <folder>/expected/sums.csv
# Static checks: disclaimer box, README fields, valid JSON, each manifest.json against the schema in
# docs/RUN_MANIFEST.md, relative links resolve, no paragraph over 400 characters, size budget, the scan
# (no run id, order number, registry name, account number, internal image tag, local path or email address).
# Needs python3 (standard library only). --real also needs Docker and a few minutes.
set -euo pipefail
cd "$(dirname "$0")/.."

if [ "${1:-}" = "--real" ]; then
  [ $# -eq 2 ] || { echo "usage: bash tests/test_examples.sh --real <examples/folder>" >&2; exit 2; }
  MODE=real; TARGET="$2"
else
  MODE=static; TARGET=""
fi

python3 -I - "$MODE" "$TARGET" <<'PY'
import csv, gzip, json, math, os, re, subprocess, sys, tempfile, shutil

mode, target = sys.argv[1], sys.argv[2]
ROOT = os.getcwd()
EX = os.path.join(ROOT, "examples")
BUDGET = 15 * 1024 * 1024
errors = []


def err(msg):
    errors.append(msg)


# ---- the JSON Schema in docs/RUN_MANIFEST.md section 4 (a small validator: no third-party package) ----
def load_schema():
    text = open(os.path.join(ROOT, "docs", "RUN_MANIFEST.md"), encoding="utf-8").read()
    for block in re.findall(r"```json\n(.*?)\n```", text, re.S):
        if '"$schema"' in block and "required" in block:
            return json.loads(block)
    raise SystemExit("no JSON Schema block in docs/RUN_MANIFEST.md")


def check(node, value, path, root, out):
    if "$ref" in node:
        node = root["definitions"][node["$ref"].split("/")[-1]]
    t = node.get("type")
    if t is not None:
        types = t if isinstance(t, list) else [t]
        ok = False
        for ty in types:
            if (ty == "object" and isinstance(value, dict)) or (ty == "array" and isinstance(value, list)) \
               or (ty == "string" and isinstance(value, str)) or (ty == "null" and value is None) \
               or (ty == "boolean" and isinstance(value, bool)) \
               or (ty == "integer" and isinstance(value, int) and not isinstance(value, bool)) \
               or (ty == "number" and isinstance(value, (int, float)) and not isinstance(value, bool)):
                ok = True
        if not ok:
            out.append("%s: type %r expected, got %r" % (path, t, type(value).__name__))
            return
    if "const" in node and value != node["const"]:
        out.append("%s: must be %r" % (path, node["const"]))
    if "enum" in node and value not in node["enum"]:
        out.append("%s: %r not in %r" % (path, value, node["enum"]))
    if isinstance(value, str):
        if "pattern" in node and not re.search(node["pattern"], value):
            out.append("%s: %r does not match %s" % (path, value, node["pattern"]))
        if "minLength" in node and len(value) < node["minLength"]:
            out.append("%s: too short" % path)
        if "maxLength" in node and len(value) > node["maxLength"]:
            out.append("%s: too long" % path)
    if isinstance(value, (int, float)) and not isinstance(value, bool):
        if "minimum" in node and value < node["minimum"]:
            out.append("%s: below %s" % (path, node["minimum"]))
        if "maximum" in node and value > node["maximum"]:
            out.append("%s: above %s" % (path, node["maximum"]))
    if isinstance(value, dict):
        for k in node.get("required", []):
            if k not in value:
                out.append("%s: missing %s" % (path, k))
        props = node.get("properties", {})
        if node.get("additionalProperties") is False:
            for k in value:
                if k not in props:
                    out.append("%s: unexpected key %s" % (path, k))
        for k, sub in props.items():
            if k in value:
                check(sub, value[k], path + "." + k, root, out)
    if isinstance(value, list) and "items" in node:
        for i, v in enumerate(value):
            check(node["items"], v, "%s[%d]" % (path, i), root, out)


# ---- the scan ----
FORBIDDEN = [
    ("a run id", re.compile(r"d\d{2,5}-u\d+-o\d+")),
    ("a registry name", re.compile(r"amazonaws\.com|\.dkr\.ecr\.|arn:aws", re.I)),
    ("an internal image tag", re.compile(r"\b(gate-|v31-)", re.I)),
    ("a local path", re.compile(r"([A-Za-z]:[\\/](Users|Windows|temp)|/Users/|/home/|/tmp/)", re.I)),
    ("an email address", re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")),
    ("an order number", re.compile(r"\border[ _#-]*(id|number|no)?[ _:#=-]*\d{2,}", re.I)),
]
TWELVE = re.compile(r"(?<![0-9A-Za-z])[0-9]{12}(?![0-9A-Za-z])")  # an account number; checked only in .md and .json


def read_text(path):
    op = gzip.open(path, "rt", encoding="utf-8", errors="replace") if path.endswith(".gz") else open(path, encoding="utf-8", errors="replace")
    with op as fh:
        return fh.read()


def scan(folder):
    for dp, _dn, fns in os.walk(folder):
        for fn in fns:
            p = os.path.join(dp, fn)
            rel = os.path.relpath(p, ROOT).replace("\\", "/")
            text = fn + "\n" + read_text(p)
            for what, rx in FORBIDDEN:
                if rx.search(text):
                    err("%s: scan found %s" % (rel, what))
            if fn.endswith((".md", ".json")) and TWELVE.search(text):
                err("%s: scan found a 12-digit number (account number?)" % rel)


# ---- static checks ----
def static():
    if not os.path.isdir(EX):
        err("examples/ is missing")
        return
    schema = load_schema()
    DISC = ["These are examples", "approximations produced by CAT", "https://cat-apps.com", "`v3.2.0`", "not for regulatory use", "Replace them with your own"]
    folders = sorted(d for d in os.listdir(EX) if os.path.isdir(os.path.join(EX, d)))
    if len(folders) < 6:
        err("expected at least 6 example folders, found %d" % len(folders))
    top = os.path.join(EX, "README.md")
    if not os.path.isfile(top):
        err("examples/README.md missing")
    else:
        t = open(top, encoding="utf-8").read()
        for s in DISC:
            if s not in t:
                err("examples/README.md: disclaimer lacks %r" % s)
        for d in folders:
            if "(%s/README.md)" % d not in t:
                err("examples/README.md: does not link %s" % d)
    pinned = None
    pins = open(os.path.join(ROOT, "docs", "PINS_v3.md"), encoding="utf-8").read()
    m = re.search(r"digest `(sha256:[0-9a-f]{64})`", pins)
    if m:
        pinned = m.group(1)
    for d in folders:
        base = os.path.join(EX, d)
        for sub in ("inputs", "tables", "expected"):
            if not os.path.isdir(os.path.join(base, sub)):
                err("%s: missing %s/" % (d, sub))
        rp = os.path.join(base, "README.md")
        if not os.path.isfile(rp):
            err("%s: README.md missing" % d)
            continue
        t = open(rp, encoding="utf-8").read()
        lines = t.splitlines()
        # disclaimer box first: first non-heading, non-blank block is the blockquote
        body = [l for l in lines if l.strip() and not l.startswith("#")]
        if not body or not body[0].startswith("> "):
            err("%s/README.md: the disclaimer box must come first" % d)
        for s in DISC:
            if s not in t:
                err("%s/README.md: disclaimer lacks %r" % (d, s))
        for field in ("Level:", "Date it ran:", "Image:", "MOVES time:", "What you give:", "bash moves_anywhere/run.sh my_run",
                      "Used if you copy it into your inputs (3.2.0)", "docs/input_tables.csv"):
            if field not in t:
                err("%s/README.md: field %r missing" % (d, field))
        if pinned and pinned not in t:
            err("%s/README.md: pinned digest not stated" % d)
        # every table file is listed in the README table
        for fn in sorted(os.listdir(os.path.join(base, "tables"))) if os.path.isdir(os.path.join(base, "tables")) else []:
            if "`%s`" % fn not in t:
                err("%s/README.md: tables/%s is not in the table" % (d, fn))
        # relative links resolve (the repository link check does not cover examples/)
        for link in re.findall(r"\]\(([^)\s]+)\)", t):
            if re.match(r"[a-z]+:", link) or link.startswith("#"):
                continue
            tgt = os.path.normpath(os.path.join(base, link.split("#")[0]))
            if not os.path.exists(tgt):
                err("%s/README.md: broken link %s" % (d, link))
        # JSON valid, manifest against the schema
        for dp, _dn, fns in os.walk(base):
            for fn in fns:
                if fn.endswith(".json"):
                    try:
                        json.load(open(os.path.join(dp, fn), encoding="utf-8"))
                    except Exception as e:
                        err("%s: invalid JSON (%s)" % (os.path.relpath(os.path.join(dp, fn), ROOT), e))
        mp = os.path.join(base, "expected", "manifest.json")
        if os.path.isfile(mp):
            man = json.load(open(mp, encoding="utf-8"))
            out = []
            check(schema, man, "manifest", schema, out)
            for o in out:
                err("%s/expected/manifest.json: %s" % (d, o))
            if man.get("run_id") is not None:
                err("%s/expected/manifest.json: run_id must be null" % d)
            if man.get("image", {}).get("name") != "tmf77/moves-anywhere:v3.2.0":
                err("%s/expected/manifest.json: image name is not tmf77/moves-anywhere:v3.2.0" % d)
            if pinned and man.get("image", {}).get("digest") != pinned:
                err("%s/expected/manifest.json: image digest is not the pinned one" % d)
            if man.get("status") != "ok":
                err("%s/expected/manifest.json: status is not ok" % d)
        else:
            err("%s: expected/manifest.json missing" % d)
        if not os.path.isfile(os.path.join(base, "expected", "sums.csv")):
            err("%s: expected/sums.csv missing" % d)
    # paragraph rule, with the repository's own checker
    mds = [os.path.join(EX, "README.md")] + [os.path.join(EX, d, "README.md") for d in folders if os.path.isfile(os.path.join(EX, d, "README.md"))]
    r = subprocess.run([sys.executable, "-I", os.path.join(ROOT, ".github", "scripts", "check_paragraphs.py")] + mds, capture_output=True, text=True)
    if r.returncode != 0:
        err("paragraph check failed:\n" + (r.stdout + r.stderr).strip())
    # size budget
    total = sum(os.path.getsize(os.path.join(dp, f)) for dp, _d, fs in os.walk(EX) for f in fs)
    if total > BUDGET:
        err("examples/ is %.1f MB, over the 15 MB budget" % (total / 1048576))
    print("examples/ is %.1f MB of 15 MB" % (total / 1048576))
    scan(EX)


# ---- --real: rerun one example and compare sums ----
def read_sums(path):
    with open(path, newline="", encoding="utf-8") as fh:
        return {(r["file"], r["key"], r["column"]): (int(r["rows"]), float(r["sum"])) for r in csv.DictReader(fh)}


def real(folder):
    folder = os.path.abspath(folder)
    exp = os.path.join(folder, "expected")
    man = json.load(open(os.path.join(exp, "manifest.json"), encoding="utf-8"))
    image = "tmf77/moves-anywhere@" + man["image"]["digest"]
    work = tempfile.mkdtemp(prefix="example_rerun_")
    try:
        run_dir = os.path.join(work, "my_run")
        shutil.copytree(os.path.join(folder, "inputs"), run_dir)
        print("running %s with %s (this takes minutes)" % (os.path.basename(folder), image))
        env = dict(os.environ, MSYS_NO_PATHCONV="1")
        r = subprocess.run([shutil.which("bash") or "bash", "moves_anywhere/run.sh", run_dir.replace(os.sep, "/"), "--image", image], env=env, cwd=ROOT)
        if r.returncode != 0:
            err("run.sh exited %d" % r.returncode)
            return
        want = read_sums(os.path.join(exp, "sums.csv"))
        if not want:
            err("expected/sums.csv has no rows to compare (results of this example are not stored)")
            return
        for (fname, key, col), (rows, s) in sorted(want.items()):
            raw = os.path.join(run_dir, fname[:-3] if fname.endswith(".gz") else fname)
            if not os.path.isfile(raw):
                err("rerun did not write %s" % raw)
                continue
            kcol = key.split("=")[0] if key else None
            kval = key.split("=")[1] if key else None
            vals, n = [], 0
            with open(raw, newline="", encoding="utf-8") as fh:
                rd = csv.DictReader(fh)
                for rec in rd:
                    if kcol is None or rec[kcol] == kval:
                        n += 1
                        try:
                            vals.append(float(rec[col]))
                        except ValueError:
                            pass
            got = math.fsum(vals)
            rel = abs(got - s) / max(abs(s), 1e-300) if s != 0 else abs(got)
            if n != rows or rel >= 1e-9:
                err("%s %s %s: rows %d vs %d, sum %r vs %r (relative difference %.3g)" % (fname, key, col, n, rows, got, s, rel))
        print("compared %d sums" % len(want))
    finally:
        shutil.rmtree(work, ignore_errors=True)


if mode == "real":
    real(target)
else:
    static()

if errors:
    print("\nFAIL: %d problem(s)" % len(errors))
    for e in errors:
        print(" - " + e)
    sys.exit(1)
print("OK: examples checks passed" if mode == "static" else "OK: rerun matches expected/sums.csv")
PY
