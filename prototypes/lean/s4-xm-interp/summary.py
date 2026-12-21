"""Print a resolved document (the JSON `xm-resolve` writes) as a readable table.

usage: python summary.py out/<doc>.resolved.json [--bound]   (--bound: only during-bound surfaces)
"""
import json
import sys

sys.stdout.reconfigure(encoding="utf-8")


def enable(e):
    return e["state"] + ("[" + ",".join(e["rejections"]) + "]" if e.get("rejections") else "")


def dest(d):
    return d["kind"] + ("->" + "|".join(d["surfaces"]) if d["surfaces"] else "")


def main(path, bound_only):
    d = json.load(open(path, encoding="utf-8"))
    print("DOCUMENT", d["document"])
    for p in d["personas"]:
        print(f"PERSONA {p['name']} role={p['role']} norm={p['norm']} entry={p['entry']} nav={p['navigation']}")
        print(f"   reach={p['reach']}")
    for m in d["models"]:
        print("MODEL", m["name"], m["phases"])
    for c in d["commands"]:
        who = ", ".join(("auto " if i["auto"] else "") + i["norm"] for i in c["initiators"])
        print(f"COMMAND {c['name']} [{who}] terminal={c['terminalView']}")
    for c in d["cells"]:
        phase = f"{c['model']}.{c['phase']}" if c["model"] else "(no phase)"
        print(f"CELL {c['persona']} x {phase}: {c['standing']}; live={c['live']}")
        for s in c["surfaces"]:
            if bound_only and not s["bound"]:
                continue
            print(f"   {s['name']} [{s['kind']}{', bound' if s['bound'] else ''}] heading={s['heading']!r}")
            for v in s["views"]:
                print(f"      v {v['name']}: primary={v['primary']} secondary={v['secondary']} onDemand={v['onDemand']}"
                      f" defaulted={v['defaulted']} self={v['self']}")
            for o in s["commands"]:
                print(f"      c {o['name']}: {'rendered' if o['rendered'] else 'WITHHELD'} {o['prominence']}"
                      f"{' confirm' if o['confirm'] else ''} {enable(o['enablement'])} {dest(o['destination'])}")
        for m in c["selection"]:
            print(f"   after {m['slice']} ({'/'.join(m['how'])}) -> {m['surface']} (of {m['tied']}, view {m['view']})")
    u = d["unidentified"]
    print("UNIDENTIFIED entryForm=", u["entryForm"], "surfaces=", [s["name"] for s in u["surfaces"]])
    for f in d["findings"]:
        print(f"{f['level']} C-{f['check']}{' (line %d)' % f['line'] if f['line'] else ''}: {f['text']}")


if __name__ == "__main__":
    main(sys.argv[1], "--bound" in sys.argv)
