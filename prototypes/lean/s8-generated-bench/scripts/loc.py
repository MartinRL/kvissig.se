"""Lines of a Lean (or C#) file: raw, code by S7's rule, and code by a strict rule.

    python scripts/loc.py FILE...

S7's rule (the one its RESULTS.md table and PROTOCOL-4's baseline of 402 + 82 + 74 = 558 were counted by, found by
trying rules until all ten of its files gave its numbers): a line counts unless it is blank, starts with `--`, or
is a comment that opens and closes on that one line (`/-- ... -/`). The lines of a comment block that spans
several lines DO count under it. P28 is judged by this rule, because its threshold was set against numbers
counted this way.

The strict rule counts a line only if something is left of it once every comment is taken out (`--` to the end
of the line, `/- ... -/` nested, doc comments included). It is reported beside the other and is always lower.
For C#: `//` and `/* */`.
"""
import io
import sys


def count(path):
    text = io.open(path, encoding="utf-8").read()
    lean = path.endswith(".lean")
    line_comment, block_open, block_close = ("--", "/-", "-/") if lean else ("//", "/*", "*/")
    raw = code = depth = s7 = 0
    for line in text.split("\n")[: -1 if text.endswith("\n") else None]:
        raw += 1
        bare = line.strip()
        if bare and not bare.startswith(line_comment) and not (bare.startswith(block_open) and bare.endswith(block_close)):
            s7 += 1
        kept = ""
        i = 0
        while i < len(line):
            if depth > 0:
                if line.startswith(block_close, i):
                    depth -= 1
                    i += 2
                elif lean and line.startswith(block_open, i):
                    depth += 1
                    i += 2
                else:
                    i += 1
            elif line.startswith(block_open, i):
                depth += 1
                i += 2
            elif line.startswith(line_comment, i):
                break
            else:
                kept += line[i]
                i += 1
        if kept.strip():
            code += 1
    return raw, s7, code


if __name__ == "__main__":
    totals = [0, 0, 0]
    print("   raw   code strict")
    for path in sys.argv[1:]:
        counts = count(path)
        totals = [a + b for a, b in zip(totals, counts)]
        print("%6d %6d %6d  %s" % (counts + (path,)))
    if len(sys.argv) > 2:
        print("%6d %6d %6d  total" % tuple(totals))
