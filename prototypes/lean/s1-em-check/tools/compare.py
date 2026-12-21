"""Run `em lint` and `em-check` on each document and compare the three rules by position.

    python tools/compare.py            (from s1-em-check/)

For each document: YAML -> out/<label>.json, `em lint` -> out/<label>.lint.txt (run from the
folder that holds the document's `.emlang.yaml` where there is one), `em-check --rules` ->
out/<label>.lean.txt and `em-check --rules --gated` -> out/<label>.lean-gated.txt. A finding is
(line, column, rule). Prints one row per document and rule, and writes out/agreement.md.
`em-check` (no flag) -> out/<label>.folds.txt holds the fold report.
"""
import os
import re
import subprocess
import sys
from collections import Counter

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
KVISSIG = os.path.abspath(os.path.join(HERE, "..", "..", ".."))
XMLANG = os.path.abspath(os.path.join(KVISSIG, "..", "xmlang"))
EXE = os.path.join(HERE, ".lake", "build", "bin", "em-check.exe")
RULES = ["em-then-outside-query", "em-state-without-fold", "em-fold-shape"]

# label, lint working directory, path given to `em lint`
DOCS = [
    ("mer-eller-mindre", KVISSIG, "specs/mer-eller-mindre.em.yaml"),
    ("blindbudet", KVISSIG, "specs/blindbudet.em.yaml"),
    ("tank-till-tusen", KVISSIG, "specs/tank-till-tusen.em.yaml"),
    ("lob-ap", os.path.join(XMLANG, "rfcs", "0001-evidence"), "lob-ap.em.yaml"),
    ("time-off", os.path.join(XMLANG, "src", "samples", "RequestSample", "Specs"), "time-off.em.yaml"),
]
MINE = [
    ("fixture-fold-shape", os.path.join(HERE, "fixtures"), "fold-shape.em.yaml"),
    ("fixture-query", os.path.join(HERE, "fixtures"), "query.em.yaml"),
    ("ring", os.path.join(HERE, "ring"), "ring.em.yaml"),
    ("backwards", os.path.join(HERE, "ring"), "backwards.em.yaml"),
]

LINE = re.compile(r"^.*?:(\d+):(\d+): (error|warning|info): .* \[([a-z-]+)\]\s*$")


def findings(text):
    found = Counter()
    for line in text.splitlines():
        m = LINE.match(line)
        if m and m.group(4) in RULES:
            found[(int(m.group(1)), int(m.group(2)), m.group(4))] += 1
    return found


def run(cmd, cwd):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True)
    return p.returncode, p.stdout.decode("utf-8", "replace") + p.stderr.decode("utf-8", "replace")


def save(name, text):
    with open(os.path.join(HERE, "out", name), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def main():
    os.makedirs(os.path.join(HERE, "out"), exist_ok=True)
    rows = []
    for label, cwd, path in DOCS + MINE:
        js = os.path.join(HERE, "out", label + ".json")
        rc, said = run([sys.executable, os.path.join(HERE, "tools", "yaml2json.py"), os.path.join(cwd, path), js, "--as", path], HERE)
        if rc != 0:
            raise SystemExit(f"{label}: yaml2json failed: {said}")
        rc_lint, lint = run(["em", "lint", path], cwd)
        if "[" not in lint and "OK" not in lint:
            rc_lint, lint = run(["em", "lint", path], cwd)  # one retry: the machine is short of memory
        save(label + ".lint.txt", lint)
        _, lean = run([EXE, "--rules", js], HERE)
        save(label + ".lean.txt", lean)
        _, gated = run([EXE, "--rules", "--gated", js], HERE)
        save(label + ".lean-gated.txt", gated)
        _, folds = run([EXE, "--folds", js], HERE)
        save(label + ".folds.txt", folds)
        ref, text, gate = findings(lint), findings(lean), findings(gated)
        for rule in RULES:
            pick = lambda c: Counter({k: v for k, v in c.items() if k[2] == rule})
            r, t, g = pick(ref), pick(text), pick(gate)
            extra = sorted((t - r).elements())
            missing = sorted((r - t).elements())
            rows.append((label, rule, sum(r.values()), sum(t.values()), sum(g.values()),
                         "yes" if r == t else "NO", "yes" if r == g else "NO",
                         "; ".join(f"+{l}:{c}" for l, c, _ in extra) + ("; " if extra and missing else "") + "; ".join(f"-{l}:{c}" for l, c, _ in missing)))
        summary = lint.strip().splitlines()[-1] if lint.strip() else "(no output)"
        print(f"{label}: em lint exit {rc_lint}: {summary}")
    head = "| Document | Rule | `em lint` | Lean, dialect text | Lean, gated | text agrees | gated agrees | difference (line:col) |\n| --- | --- | --- | --- | --- | --- | --- | --- |\n"
    table = head + "".join("| " + " | ".join(str(x) for x in row) + " |\n" for row in rows)
    save("agreement.md", table)
    print(table)


if __name__ == "__main__":
    main()
