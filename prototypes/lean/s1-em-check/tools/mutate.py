"""Post hoc, not registered: can the weak property see a wrong order in these documents?

    python tools/mutate.py            (from s1-em-check/, after tools/compare.py)

For every fold test of the five documents, mutants of its event list are added to the same
document as further fold tests: each swap of two neighbouring events with different names, and
each removal of one event. A mutant holds the same event types as its fold test (a removal may
lose one), so the model's query is the same or smaller and the weak verdict on the original
fold tests is not disturbed. `em-check --folds` then says which mutants are weakly producible.

A swap that is accepted is an order the weak property cannot tell from the written one. A
removal that is accepted is a history with a step left out that is still a possible history at
the level of event names. Writes out/mutants.md.
"""
import json
import os
import re
import subprocess

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXE = os.path.join(HERE, ".lake", "build", "bin", "em-check.exe")
LABELS = ["mer-eller-mindre", "blindbudet", "tank-till-tusen", "lob-ap", "time-off"]


def is_fold(t):
    return (not t["when"] and len(t["then"]) == 1 and t["then"][0]["kind"] == "state"
            and t["given"] and all(g["kind"] == "event" for g in t["given"]))


def main():
    lines = ["| Document | Fold tests | Swaps | Swaps rejected | Removals | Removals rejected |", "| --- | --- | --- | --- | --- | --- |"]
    accepted = []
    for label in LABELS:
        with open(os.path.join(HERE, "out", label + ".json"), encoding="utf-8") as f:
            data = json.load(f)
        folds = 0
        for doc in data["docs"]:
            for s in doc["slices"]:
                extra = []
                for t in s["tests"]:
                    if not is_fold(t):
                        continue
                    folds += 1
                    g = t["given"]
                    for i in range(len(g) - 1):
                        if g[i]["name"] != g[i + 1]["name"]:
                            extra.append(dict(t, name=f"MUT swap {i} | {t['name']}", given=g[:i] + [g[i + 1], g[i]] + g[i + 2:]))
                    if len(g) > 1:
                        for i in range(len(g)):
                            extra.append(dict(t, name=f"MUT drop {i} | {t['name']}", given=g[:i] + g[i + 1:]))
                s["tests"] = s["tests"] + extra
        path = os.path.join(HERE, "out", label + ".mut.json")
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            json.dump(data, f, ensure_ascii=False)
        out = subprocess.run([EXE, "--folds", path], capture_output=True).stdout.decode("utf-8", "replace").splitlines()
        count = {("swap", True): 0, ("swap", False): 0, ("drop", True): 0, ("drop", False): 0}
        for n, line in enumerate(out):
            m = re.match(r'^fold \d+ ".*" / "MUT (swap|drop) (\d+) \| (.*)"$', line)
            if not m:
                continue
            ok = "weak ok" in out[n + 2]
            count[(m.group(1), ok)] += 1
            if ok and m.group(1) == "swap":
                accepted.append(f"- {label}, \"{m.group(3)}\": {out[n + 1].split('<- ')[1]}")
        sw, dr = count[("swap", True)] + count[("swap", False)], count[("drop", True)] + count[("drop", False)]
        lines.append(f"| {label} | {folds} | {sw} | {count[('swap', False)]} | {dr} | {count[('drop', False)]} |")
    text = "\n".join(lines) + "\n\nSwaps the weak property accepts:\n\n" + ("\n".join(accepted) if accepted else "(none)") + "\n"
    with open(os.path.join(HERE, "out", "mutants.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(text)


if __name__ == "__main__":
    main()
