"""YAML -> wire JSON for em-emit. Stands where YamlDotNet's representation model stands.

Every scalar stays the text the author wrote (yaml.BaseLoader: no bool/int/null typing), as
YamlScalarNode.Value does. A map is written as ["o", [key, value], ...] and a list as
["a", value, ...] so that a map keeps its order through any JSON reader.
"""
import json
import sys

import yaml


def wire(node):
    if isinstance(node, dict):
        return ["o"] + [[key, wire(value)] for key, value in node.items()]
    if isinstance(node, list):
        return ["a"] + [wire(item) for item in node]
    return node


def main(source, target):
    with open(source, encoding="utf-8") as handle:
        document = yaml.load(handle, Loader=yaml.BaseLoader)
    with open(target, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(wire(document), handle, ensure_ascii=False)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
