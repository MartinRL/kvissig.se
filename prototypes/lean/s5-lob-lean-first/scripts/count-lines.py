"""Lines of Lean per file: raw, and code (neither blank nor comment).

Run from the spike's folder: python scripts/count-lines.py
A line is a comment line when it lies wholly inside a block comment (/- ... -/, doc comments included)
or starts with `--`. A code line with a trailing comment counts as code.
"""
import glob
import io
import sys


def count(path):
    raw = 0
    code = 0
    depth = 0
    for line in io.open(path, encoding="utf-8"):
        raw += 1
        text = line.strip()
        has_code = False
        i = 0
        while i < len(text):
            two = text[i:i + 2]
            if two == "/-":
                depth += 1
                i += 2
            elif two == "-/" and depth > 0:
                depth -= 1
                i += 2
            elif depth == 0 and two == "--":
                break
            else:
                if depth == 0 and not text[i].isspace():
                    has_code = True
                i += 1
        if has_code:
            code += 1
    return raw, code


def main():
    files = sorted(glob.glob("S5/*.lean")) + ["S5.lean"] + sorted(glob.glob("scripts/*.lean"))
    total_raw = 0
    total_code = 0
    for path in files:
        raw, code = count(path)
        total_raw += raw
        total_code += code
        print("%-28s %5d %5d" % (path.replace("\\", "/"), raw, code))
    print("%-28s %5d %5d" % ("total", total_raw, total_code))


if __name__ == "__main__":
    sys.exit(main())
