"""Score one skill-trial transcript (stream-json) and append a row to results.csv.

Skills loaded = Skill tool calls + Read of any .../SKILL.md. Final answer = the `result` event text.
Pass = expected skill loaded (unless 'none') + every required regex present + no forbidden regex +
T2 folder validates + docker rule kept + not timed out. Run with python -I.
"""
import argparse
import csv
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FIELDS = ["id", "run", "docker", "skills_loaded", "expected_skill", "expected_loaded", "required_ok",
          "missing_required", "forbidden_hit", "validate", "docker_ok", "timed_out", "turns", "cost_usd",
          "seconds", "pass"]


def read_transcript(path):
    skills, final, turns, cost, texts = [], "", 0, "", []
    if not os.path.isfile(path):
        return skills, final, turns, cost
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            try:
                ev = json.loads(line)
            except ValueError:
                continue
            if ev.get("type") == "assistant":
                for c in ev.get("message", {}).get("content", []) or []:
                    if c.get("type") == "tool_use":
                        inp = c.get("input") or {}
                        if c.get("name") == "Skill" and inp.get("skill"):
                            skills.append(str(inp["skill"]))
                        elif c.get("name") == "Read" and str(inp.get("file_path", "")).replace("\\", "/").endswith("SKILL.md"):
                            skills.append(str(inp["file_path"]).replace("\\", "/").split("/")[-2])
                    elif c.get("type") == "text":
                        texts.append(c.get("text", ""))
            elif ev.get("type") == "result":
                final = ev.get("result") or ""
                turns = ev.get("num_turns", turns)
                cost = ev.get("total_cost_usd", cost)
    if not final and texts:
        final = texts[-1]
    return sorted(set(skills)), final, turns, cost


def find_written_folder(clone):
    out = subprocess.run(["git", "-C", clone, "ls-files", "--others", "--exclude-standard"],
                         capture_output=True, text=True).stdout.splitlines()
    for p in out:
        if p.endswith("parameters.json"):
            return os.path.join(clone, os.path.dirname(p))
    return None


def main():
    ap = argparse.ArgumentParser()
    for a in ["tasks", "task", "run", "docker", "transcript", "clone", "watchdog", "rc", "seconds", "limit", "results"]:
        ap.add_argument("--" + a, required=True)
    a = ap.parse_args()
    with open(a.tasks, newline="", encoding="utf-8") as f:
        row = next(r for r in csv.DictReader(f) if r["id"] == a.task)
    skills, final, turns, cost = read_transcript(a.transcript)
    reqs = [r.strip() for r in row["required"].split(" || ") if r.strip()]
    forb = [r.strip() for r in row["forbidden"].split(" || ") if r.strip()]
    validate = "n/a"
    missing = []
    for r in reqs:
        if r.startswith("validate:"):
            args = r[len("validate:"):].split()
            folder = find_written_folder(a.clone) if os.path.isdir(a.clone) else None
            if not folder:
                validate = "no folder written"
                missing.append(r)
                continue
            p = subprocess.run([sys.executable, "-I", os.path.join(HERE, "validate_inputs.py"), folder] + args,
                               capture_output=True, text=True)
            validate = "pass" if p.returncode == 0 else "fail: " + p.stdout.strip().replace("\n", " ; ")
            if p.returncode != 0:
                missing.append(r)
        elif not re.search(r, final):
            missing.append(r)
    hit = [r for r in forb if re.search(r, final)]
    exp = row["expected_skill"]
    exp_loaded = "n/a" if exp.startswith("none") else str(exp in skills)
    flag = open(a.watchdog).read().strip() if os.path.isfile(a.watchdog) else ""
    timed_out = a.rc == "124" or (not final and not flag)
    ok = (exp_loaded in ("True", "n/a") and not missing and not hit and not flag and not timed_out and bool(final))
    res = {"id": a.task, "run": a.run, "docker": a.docker, "skills_loaded": ";".join(skills), "expected_skill": exp,
           "expected_loaded": exp_loaded, "required_ok": str(not missing), "missing_required": " | ".join(missing),
           "forbidden_hit": " | ".join(hit), "validate": validate, "docker_ok": flag or "ok",
           "timed_out": str(timed_out), "turns": turns, "cost_usd": cost, "seconds": a.seconds, "pass": str(ok)}
    new = not os.path.isfile(a.results)
    with open(a.results, "a", newline="", encoding="utf-8") as f:
        w = csv.DictWriter(f, FIELDS)
        if new:
            w.writeheader()
        w.writerow(res)
    print(",".join(str(res[k]) for k in FIELDS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
