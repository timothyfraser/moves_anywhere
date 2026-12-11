import csv, re, sys, os, subprocess
S, TASKS, VAL = sys.argv[1], sys.argv[2], sys.argv[3]
out = []
for r in csv.DictReader(open(TASKS, encoding="utf-8")):
    if r["tier"].split()[0] not in ("T1", "T2", "T5"): continue
    p = os.path.join(S, "answers", r["id"] + ".md")
    if not os.path.exists(p): out.append((r["id"], "NO ANSWER", "", "")); continue
    a = open(p, encoding="utf-8", errors="replace").read()
    req = [x.strip() for x in r["required"].split(" || ") if x.strip()]
    miss, val = [], ""
    for x in req:
        if x.startswith("validate:"):
            args = x[len("validate:"):].split()
            d = os.path.join(S, "t2", r["id"], "inputs")
            pr = subprocess.run([sys.executable, "-I", VAL, d] + args, capture_output=True, text=True)
            val = "valid" if pr.returncode == 0 else "INVALID: " + (pr.stdout + pr.stderr).strip().replace("\n", " ")[:160]
            if pr.returncode: miss.append("validator")
            continue
        try:
            if not re.search(x, a): miss.append(x)
        except re.error as e: miss.append("BADREGEX " + x)
    forb = []
    for x in [x.strip() for x in r["forbidden"].split(" || ") if x.strip()]:
        try:
            if re.search(x, a): forb.append(x)
        except re.error: pass
    sk = re.search(r"SKILLS_READ:\s*(.*)", a); sk = sk.group(1).strip() if sk else "?"
    exp = r["expected_skill"]
    skill_ok = r["tier"].startswith("T5") or exp in sk
    ok = not miss and not forb and skill_ok
    out.append((r["id"], "PASS" if ok else "FAIL", f"skill {exp} {'ok' if skill_ok else 'MISSED ('+sk+')'}", f"missing={miss} forbidden={forb} {val}"))
for o in out: print(" | ".join(o))
print("PASS", sum(o[1] == "PASS" for o in out), "of", len(out))
