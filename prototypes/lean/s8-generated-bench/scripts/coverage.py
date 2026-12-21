# S6 step 3: format the coverage table the C# runner wrote (TSV) as Markdown tables.
# Reporting only: nothing here takes part in the comparison.
# Usage: python scripts/coverage.py out/main.coverage.tsv
import io
import sys
from collections import defaultdict

rows = [line.rstrip("\n").split("\t") for line in io.open(sys.argv[1], encoding="utf-8")]
OUTCOMES = ["accepted", "rejected", "thrown"]
PHASES = ["NotCreated", "Lobby", "Started", "Ended"]
COMMANDS = ["OpenAuction", "JoinAuction", "StartAuction", "PlaceBid", "RevealLot", "AskNextLot", "EndAuction"]


def table(header, lines):
    print("| " + " | ".join(header) + " |")
    print("| " + " | ".join(["---"] + ["---:"] * (len(header) - 1)) + " |")
    for line in lines:
        print("| " + " | ".join(str(x) for x in line) + " |")
    print()


def by_outcome(section):
    counts = defaultdict(lambda: defaultdict(int))
    for r in rows:
        if r[0] == section:
            counts[r[1]][r[2]] += int(r[3])
    return counts


cells = defaultdict(int)
for r in rows:
    if r[0] == "cell":
        cells[(r[1], r[2], r[3])] += int(r[4])
total = {o: sum(v for k, v in cells.items() if k[2] == o) for o in OUTCOMES}
print("decisions: %d (%s)\n" % (sum(total.values()), ", ".join("%d %s" % (total[o], o) for o in OUTCOMES)))

print("### Decisions per command per phase: accepted / rejected / thrown\n")
table(["Command"] + PHASES + ["All phases"],
      [[c] + [" / ".join(str(cells[(c, p, o)]) for o in OUTCOMES) for p in PHASES]
       + [" / ".join(str(sum(cells[(c, p, o)] for p in PHASES)) for o in OUTCOMES)] for c in COMMANDS])
empty = [(c, p) for c in COMMANDS for p in PHASES if not any(cells[(c, p, o)] for o in OUTCOMES)]
print("cells with no decision: %s\n" % (empty or "none, 28 of 28 are exercised"))

print("### Rejections and throws, by name\n")
names = defaultdict(int)
for r in rows:
    if r[0] == "detail":
        names[(r[3], r[4])] += int(r[5])
table(["Outcome", "Name", "Decisions"], [[k[0], k[1], v] for k, v in sorted(names.items())])

for section, title in [("exercised", "What the decisions exercised (classified from the command and the state it met)"),
                       ("intent", "What the generator intended")]:
    print("### %s\n" % title)
    counts = by_outcome(section)
    table(["Kind", "Decisions"] + OUTCOMES,
          [[k, sum(v.values())] + [v[o] for o in OUTCOMES] for k, v in sorted(counts.items())])

print("### Histories\n")
for key in ["reached", "final phase", "decisions", "accepted decisions", "lots resolved at the end",
            "players at the end", "pack"]:
    table([key, "Histories"], [[r[2], r[3]] for r in rows if r[0] == "history" and r[1] == key])

print("### Reveals and the context\n")
table(["Counter", "Value", "Decisions"], [[r[1], r[2], r[3]] for r in rows if r[0] in ("reveal", "context")])
