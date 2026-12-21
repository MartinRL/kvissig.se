"""The fold tests that fail, as a table, from the reports tools/compare.py wrote.

    python tools/failures.py          (from s1-em-check/, after tools/compare.py)

Reads out/<label>.folds.txt for the five documents and writes out/failures.md: one row per
fold test that is not producible, with where the strong search stops. The verdict column is
left to the reader of the row; RESULTS.md gives it.
"""
import os
import re

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LABELS = ["mer-eller-mindre", "blindbudet", "tank-till-tusen", "lob-ap", "time-off"]


def main():
    rows = ["| Document | Line | Test | State | Events | Weak | Strong | Strong stops after | at |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
    counts = ["| Document | Fold tests | Weak fails | Strong fails |", "| --- | --- | --- | --- |"]
    for label in LABELS:
        with open(os.path.join(HERE, "out", label + ".folds.txt"), encoding="utf-8") as f:
            text = f.read()
        blocks = re.split(r"(?m)^(?=fold \d+ )", text)
        n = weak = strong = 0
        for b in blocks:
            m = re.match(r'fold (\d+) "(.*)" / "(.*)"\n\s+(.*?) <- \[(.*)\]\n\s+weak (ok|FAIL), strong (ok|FAIL)', b)
            if not m:
                continue
            n += 1
            weak += m.group(6) == "FAIL"
            strong += m.group(7) == "FAIL"
            if m.group(6) == "ok" and m.group(7) == "ok":
                continue
            s = re.search(r"strong:\n\s+accepted up to (\d+) of (\d+): \[(.*)\]\n\s+stops at (\w+)", b)
            rows.append(f"| {label} | {m.group(1)} | {m.group(3)} | {m.group(4)} | {m.group(5)} | {m.group(6)} | {m.group(7)} | "
                        + (f"{s.group(1)} of {s.group(2)} | {s.group(4)} |" if s else "| |"))
        counts.append(f"| {label} | {n} | {weak} | {strong} |")
    text = "\n".join(counts) + "\n\n" + "\n".join(rows) + "\n"
    with open(os.path.join(HERE, "out", "failures.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print(text)


if __name__ == "__main__":
    main()
