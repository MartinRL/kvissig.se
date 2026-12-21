"""YAML -> JSON, structure only. No interpretation of xm or em happens here.

Every scalar is kept as its raw text (as YamlDotNet's RepresentationModel gives it to the C#
parsers), so `confirm: true` is the text "true" and `no`/`on` stay texts. Lean's JSON object
loses key order, so a map is written as a list that keeps it:
    map      -> ["o", [key, value, line], ...]   (line = 1-based line of the key)
    sequence -> ["a", value, ...]
    scalar   -> "text"
Only the first YAML document of a file is read (the C# parsers do the same).

usage: python yaml2json.py <doc.xm.yaml> <doc.em.yaml> [more.em.yaml ...] > out/doc.json
"""
import json
import sys

import yaml


def wire(node):
    if isinstance(node, yaml.MappingNode):
        return ["o"] + [[k.value, wire(v), k.start_mark.line + 1] for k, v in node.value]
    if isinstance(node, yaml.SequenceNode):
        return ["a"] + [wire(v) for v in node.value]
    return node.value


def read(path):
    with open(path, encoding="utf-8") as f:
        return wire(next(yaml.compose_all(f, Loader=yaml.BaseLoader)))


def main(argv):
    if len(argv) < 3:
        sys.exit(__doc__)
    doc = {"xmPath": argv[1], "emPaths": argv[2:], "xm": read(argv[1]), "em": [read(p) for p in argv[2:]]}
    sys.stdout.buffer.write(json.dumps(doc, ensure_ascii=False).encode("utf-8"))


if __name__ == "__main__":
    main(sys.argv)
