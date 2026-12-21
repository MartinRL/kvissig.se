"""emlang YAML -> JSON for em-check, keeping where each element stood.

    python tools/yaml2json.py <in.em.yaml> <out.json> [--as <name>]

The structure follows the reference parser (xmlang, Emlang/Linting/EmAst.cs): one entry per
YAML document, slices in order, a slice as a list of steps or as steps + tests, an element as
one kind key plus optional props, the swimlane split at the first '/'. A scalar stays the text
it was written as. Line and column count from one, at the element's mapping, as YamlDotNet
counts them, so a finding here and a finding of `em lint` can be compared by position.

Kind keys: those the dialect text lists and those the parser accepts (they differ: the text
has trg/trigger and err/exception, the parser translator and rej/rejection).
"""
import io
import json
import sys

import yaml

KINDS = {
    "a": "actor", "actor": "actor",
    "auto": "automation", "automation": "automation",
    "t": "trigger", "trg": "trigger", "trigger": "trigger", "translator": "trigger",
    "c": "command", "cmd": "command", "command": "command",
    "e": "event", "evt": "event", "event": "event",
    "x": "exception", "err": "exception", "exception": "exception", "rej": "exception", "rejection": "exception",
    "v": "view", "view": "view",
    "s": "state", "st": "state", "state": "state",
}


def is_null(node):
    return isinstance(node, yaml.ScalarNode) and node.style is None and node.value in ("", "~", "null")


def line(node):
    return node.start_mark.line + 1


def fail(msg):
    raise SystemExit("yaml2json: " + msg)


def value(node):
    if isinstance(node, yaml.ScalarNode):
        return None if is_null(node) else node.value
    if isinstance(node, yaml.SequenceNode):
        return [value(n) for n in node.value]
    if isinstance(node, yaml.MappingNode):
        return {"map": [{"k": k.value, "v": value(v)} for k, v in node.value]}
    return None


def element(node):
    if not isinstance(node, yaml.MappingNode):
        fail(f"element must be a mapping at line {line(node)}")
    out = {"line": line(node), "col": node.start_mark.column + 1, "props": [], "lane": ""}
    for k, v in node.value:
        key = k.value
        if key == "props":
            if not is_null(v):
                if not isinstance(v, yaml.MappingNode):
                    fail(f"props must be a mapping at line {line(v)}")
                out["props"] = [{"k": pk.value, "v": value(pv)} for pk, pv in v.value]
        elif key in KINDS:
            if "kind" in out:
                fail(f"element has multiple type keys at line {line(node)}")
            name = (v.value if isinstance(v, yaml.ScalarNode) else "").strip()
            if not name or name.endswith("/"):
                fail(f"element has no name or ends with '/' at line {line(k)}")
            if "/" in name:
                lane, name = name.split("/", 1)
                out["lane"], name = lane.strip(), name.strip()
            out["kind"], out["name"] = KINDS[key], name
        else:
            fail(f'unknown key "{key}" at line {line(k)}')
    if "kind" not in out:
        fail(f"element missing type at line {line(node)}")
    return out


def elements(node):
    if is_null(node):
        return []
    if not isinstance(node, yaml.SequenceNode):
        fail(f"expected sequence at line {line(node)}")
    return [element(n) for n in node.value]


def test(name, node):
    out = {"name": name, "line": line(node), "given": [], "when": [], "then": []}
    if is_null(node):
        return out
    for k, v in node.value:
        if k.value not in ("given", "when", "then"):
            fail(f'unknown test key "{k.value}" at line {line(k)}')
        out[k.value] = elements(v)
    return out


def slice_(name, node):
    out = {"name": name, "line": line(node), "steps": [], "tests": []}
    if is_null(node):
        return out
    if isinstance(node, yaml.SequenceNode):
        out["steps"] = elements(node)
        return out
    for k, v in node.value:
        if k.value == "steps":
            out["steps"] = elements(v)
        elif k.value == "tests":
            out["tests"] = [] if is_null(v) else [test(tk.value, tv) for tk, tv in v.value]
        else:
            fail(f'unknown slice key "{k.value}" at line {line(k)}')
    return out


def document(root):
    slices = []
    if root is None or is_null(root):
        return {"slices": slices}
    for k, v in root.value:
        if k.value != "slices":
            fail(f'unknown top-level key "{k.value}" at line {line(k)}')
        if not is_null(v):
            slices = [slice_(sk.value, sv) for sk, sv in v.value]
    return {"slices": slices}


def main(argv):
    if len(argv) < 3:
        fail("usage: yaml2json.py <in.em.yaml> <out.json> [--as <name>]")
    src, dst = argv[1], argv[2]
    name = argv[4] if len(argv) > 4 and argv[3] == "--as" else src
    with io.open(src, encoding="utf-8-sig") as f:
        docs = [document(root) for root in yaml.compose_all(f)]
    with io.open(dst, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"file": name, "docs": docs}, f, ensure_ascii=False)


if __name__ == "__main__":
    main(sys.argv)
