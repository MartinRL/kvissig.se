"""S4 differential comparison: the Lean resolver against the C# side.

Two levels, because the C# has no resolver:

  L1  out/<doc>.csharp.json (csharp/Program.cs: XmParser, EmParser, XmLinter of the released
      packages) against out/<doc>.resolved.json (xm-resolve). Mechanical, all four documents.
  L2  the hand-written selectors of the three games ({Auction,Game,Tank}Surfaces.Select and
      the commands their Screen functions build), read by hand into the rows below with
      file and line, against the Lean cell, selection and rendered commands for the same
      situation. The rows are data read off the C#; nothing in them is computed.

usage: python compare.py            (writes out/compare.md, prints the counts)
"""
import json
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")

DOCS = ["blindbudet", "tank-till-tusen", "mer-eller-mindre", "lob-ap"]


def load(doc):
    lean = json.load(open(f"out/{doc}.resolved.json", encoding="utf-8"))
    cs = json.load(open(f"out/{doc}.csharp.json", encoding="utf-8"))
    return lean, cs


def lean_surfaces(lean):
    """Every written surface, by name, as it shows in the first cell that has it."""
    found = {}
    for cell in lean["cells"]:
        for s in cell["surfaces"]:
            if s["kind"] == "composed":
                found.setdefault(s["name"], s)
    return found


def cell_of(lean, persona, model, phase):
    for c in lean["cells"]:
        if c["persona"] == persona and c["model"] == model and c["phase"] == phase:
            return c
    return None


# ----------------------------------------------------------------------------- L1

def level1(doc, lean, cs, out):
    checked, diffs = 0, []

    def same(what, a, b):
        nonlocal checked
        checked += 1
        if a != b:
            diffs.append(f"{what}: Lean {a!r}, C# {b!r}")

    # personas and their normalized roles
    same("personas", [(p["name"], p["norm"]) for p in lean["personas"]], [(p["name"], p["norm"]) for p in cs["personas"]])
    # commands, initiator sets, terminal views
    same("commands", [c["name"] for c in lean["commands"]], [c["name"] for c in cs["commands"]])
    cs_cmd = {c["name"]: c for c in cs["commands"]}
    for c in lean["commands"]:
        k = cs_cmd.get(c["name"])
        if k is None:
            continue
        same(f"initiators of {c['name']}", [(i["norm"], i["origin"], i["auto"]) for i in c["initiators"]],
             [(i["norm"], i["origin"], i["auto"]) for i in k["initiators"]])
        same(f"terminal view of {c['name']}", c["terminalView"], k["terminalView"])
    # phases
    same("phases", [(m["name"], m["phases"]) for m in lean["models"]], [(m["model"], m["phases"]) for m in cs["phases"]])
    # live commands per phase (success scenarios)
    first = lean["personas"][0]["name"]
    for m in lean["models"]:
        for ph in m["phases"]:
            live_cs = sorted({s["command"] for s in cs["scenarios"] if s["state"] == m["name"] and s["phase"] == ph and s["success"]})
            same(f"live in {m['name']}.{ph}", sorted(cell_of(lean, first, m["name"], ph)["live"]), live_cs)
    # surfaces as written
    ls = lean_surfaces(lean)
    same("surface names", sorted(ls), sorted(s["name"] for s in cs["surfaces"]))
    owners = {ph: [m["model"] for m in cs["phases"] if ph in m["phases"]] for m in cs["phases"] for ph in m["phases"]}
    defaulted_rows = []
    for s in cs["surfaces"]:
        l = ls.get(s["name"])
        if l is None:
            continue
        same(f"{s['name']}.for", l["for"], s["for"])
        claims = [f"{owners[ph][0]}.{ph}" for ph in s["duringBare"] if len(owners.get(ph, [])) == 1]
        claims += [f"{m['model'].split('/')[-1].strip()}.{ph}" for m in s["duringPerModel"] for ph in m["phases"]]
        same(f"{s['name']}.during", l["during"], claims)
        same(f"{s['name']} views", [v["name"] for v in l["views"]], [v["name"] for v in s["views"]])
        for lv, cv in zip(l["views"], s["views"]):
            listed = cv["primary"] + cv["secondary"] + cv["onDemand"]
            expect = [f["name"] for f in (cv["fields"] or []) if not f["param"] and f["name"] not in listed]
            same(f"{s['name']}/{cv['name']} primary as written", lv["primary"][: len(lv["primary"]) - len(lv["defaulted"])], cv["primary"])
            same(f"{s['name']}/{cv['name']} secondary", lv["secondary"], cv["secondary"])
            same(f"{s['name']}/{cv['name']} on-demand", lv["onDemand"], cv["onDemand"])
            same(f"{s['name']}/{cv['name']} self", lv["self"], cv["self"])
            same(f"{s['name']}/{cv['name']} fields no tier lists", lv["defaulted"], expect)
            if lv["defaulted"]:
                defaulted_rows.append((s["name"], cv["name"], lv["defaulted"]))
        same(f"{s['name']} commands", [(o["name"], o["prominence"], o["confirm"], o["destination"]["surfaces"][0] if o["destination"]["kind"] == "then" else None) for o in l["commands"]],
             [(c["name"], c["prominence"], c["confirm"], c["then"]) for c in s["commands"]])

    # the linter's rules that overlap the resolver
    def lint(rule, pattern):
        return sorted({m.groups() for f in cs["lint"] if f["rule"] == rule for m in [re.search(pattern, f["message"])] if m})

    withheld_lean = sorted({m.groups() for f in lean["findings"] for m in [re.search(r"surface '(.+?)' composes '(.+?)', which is rendered to none", f["text"])] if m})
    withheld_cs = lint("xm-command-trigger-mismatch", r"surface '(.+?)' composes '(.+?)' for")
    same("composed commands rendered to none of the surface's personas (xm-command-trigger-mismatch)", withheld_lean, withheld_cs)

    cmd = {c["name"]: c for c in lean["commands"]}
    restates_lean = sorted({(s["name"], o["name"], o["destination"]["surfaces"][0]) for s in ls.values() for o in s["commands"]
                            if o["destination"]["kind"] == "then" and o["destination"]["surfaces"][0] in ls
                            and any(v["name"] == cmd[o["name"]]["terminalView"] for v in ls[o["destination"]["surfaces"][0]]["views"])})
    same("`then` that names the default destination (xm-then-restates-default)", restates_lean,
         lint("xm-then-restates-default", r"surface '(.+?)': command '(.+?)' then '(.+?)' is the destination default"))

    has_state_scenario = {s["command"] for s in cs["scenarios"] if s["state"] is not None}
    off_phase_lean = sorted({(s["name"], o["name"], claim.split(".", 1)[1]) for s in ls.values() for claim in s["during"] for o in s["commands"]
                             if o["name"] in has_state_scenario
                             and o["name"] not in cell_of(lean, first, *claim.split(".", 1))["live"]})
    same("commands composed in a phase with no success scenario (xm-command-phase-mismatch)", off_phase_lean,
         lint("xm-command-phase-mismatch", r"surface '(.+?)' offers '(.+?)' during '(.+?)'"))

    out.append(f"### {doc}\n")
    out.append(f"{checked} facts compared, {len(diffs)} differ.\n")
    for d in diffs:
        out.append(f"- DIFFERS: {d}")
    rules = sorted({f["rule"] for f in cs["lint"]})
    out.append(f"- `xm lint` rules that fired: {', '.join(rules) if rules else 'none'}")
    out.append(f"- Lean notes: {sum(1 for f in lean['findings'] if f['level'] == 'note')}, findings: {sum(1 for f in lean['findings'] if f['level'] == 'finding')}")
    if defaulted_rows:
        out.append("- fields no tier lists, which the specification defaults into `primary` and `SurfaceRenderer.Tier` (walks the written tiers only) cannot draw:")
        for s, v, fs in defaulted_rows:
            out.append(f"  - {s} / {v}: {', '.join(fs)}")
    else:
        out.append("- no composed view leaves a field out of its tiers")
    out.append("")
    return checked, len(diffs)


# ----------------------------------------------------------------------------- L2
# Rows read by hand off the C#. sender: self | peer | other | automation | navigation.
# `prev` is where the viewer was, for a peer's event (which moves nobody).
# commands = what the C# Screen function (or the hand-written screen it opts out to) offers.

def rows(game):
    lobby_host, lobby_player = "LobbyVärd", "LobbySpelare"
    if game == "blindbudet":
        src, ask, wait, res = "AuctionSurfaces.cs", "Budgivning", "Väntan", "Rundresultat"
        open_, join, start, act, reveal, nxt, end = "✍️ Open Auction", "✍️ Join Auction", "✍️ Start Auction", "✍️ Place Bid", "✍️ Reveal Lot", "✍️ Next Lot", "✍️ End Auction"
        c_start, c_act, c_next, c_end = "StartAuction", "PlaceBid", "AskNextLot", "EndAuction"
        sel, cmd_lobby, cmd_res = "21-38", "64-76", "168,177-180"
    elif game == "tank-till-tusen":
        src, ask, wait, res = "TankSurfaces.cs", "Pussel", "Väntan", "Rundresultat"
        open_, join, start, act, reveal, nxt, end = "✍️ Open Lobby", "✍️ Join Game", "✍️ Start Game", "✍️ Submit Solution", "✍️ Score Round", "✍️ Ask Next Puzzle", "✍️ End Game"
        c_start, c_act, c_next, c_end = "StartGame", "SubmitSolution", "AskNextPuzzle", "EndGame"
        sel, cmd_lobby, cmd_res = "21-37", "82-94", "165,173-176"
    else:
        src, ask, wait, res = "GameSurfaces.cs", "Riktningsfråga", "Väntan", "Rundresultat"
        open_, join, start, act, reveal, nxt, end = "✍️ Open Lobby", "✍️ Join Game", "✍️ Start Game", "✍️ Submit Direction", "✍️ Score Difference", "✍️ Ask Next Question", "✍️ End Game"
        c_start, c_act, c_next, c_end = "StartGame", "SubmitDirection", "AskNextQuestion", "EndGame"
        sel, cmd_lobby, cmd_res = "23-44", "71-83", "168,180-183"
    r = [
        ("Värd", "lobby", "host has opened, alone", open_, "self", None, lobby_host, [], f"{src}:{sel}; {cmd_lobby} (canStart = players >= 2, else no command and a footer text)"),
        ("Värd", "lobby", "a player joins (2 players)", join, "other", None, lobby_host, [c_start], f"{src}:{sel}; {cmd_lobby}"),
        ("Spelare", "lobby", "she has joined", join, "self", None, lobby_player, [], f"{src}:{sel}"),
        ("Spelare", "lobby", "another player joins", join, "peer", lobby_player, lobby_player, [], f"{src}:{sel}"),
        ("Värd", "started", "host has started", start, "self", None, ask, [c_act], f"{src}:{sel} (selection is by `viewer == HostPlayerId` and by who has answered, never by role)"),
        ("Spelare", "started", "host has started", start, "other", None, ask, [c_act], f"{src}:{sel}"),
        ("Spelare", "started", "she has answered", act, "self", None, wait, [], f"{src}:{sel}"),
        ("Spelare", "started", "another player answers, she has not", act, "peer", ask, ask, [c_act], f"{src}:{sel}"),
        ("Värd", "started", "host has answered", act, "self", None, wait, [], f"{src}:{sel}"),
        ("Värd", "started", "a player answers, host has not", act, "other", None, ask, [c_act], f"{src}:{sel}"),
    ]
    if game == "mer-eller-mindre":
        r += [
            ("Värd", "started", "all directions in, direction revealed", "✍️ Reveal Direction", "automation", None, "Riktningsavslöjande", [], f"{src}:{sel}; hand-written DirectionResultsScreen"),
            ("Spelare", "started", "all directions in, direction revealed", "✍️ Reveal Direction", "automation", None, "Riktningsavslöjande", [], f"{src}:{sel}"),
            ("Spelare", "started", "she taps through to the difference (GET, no event)", None, "navigation", None, "Skillnadsfråga", ["SubmitDifference"], "GameEndpoints.cs:213-224; Select never returns Skillnadsfråga"),
            ("Spelare", "started", "she has sized the difference", "✍️ Submit Difference", "self", None, wait, [], f"{src}:{sel}"),
            ("Värd", "started", "host has sized the difference", "✍️ Submit Difference", "self", None, wait, [], f"{src}:{sel}"),
            ("Värd", "started", "a player sizes the difference, host has not", "✍️ Submit Difference", "other", None, "Riktningsavslöjande", [], f"{src}:{sel}"),
        ]
    r += [
        ("Värd", "started", "all answers in, round scored (more rounds left)", reveal, "automation", None, res + "Värd", [c_next], f"{src}:{sel}; {cmd_res} (exactly one of {c_next} / {c_end}, by hasNext)"),
        ("Värd", "started", "all answers in, last round scored", reveal, "automation", None, res + "Värd", [c_end], f"{src}:{sel}; {cmd_res}"),
        ("Spelare", "started", "all answers in, round scored", reveal, "automation", None, res + "Spelare", [], f"{src}:{sel}; {cmd_res}"),
        ("Värd", "started", "next round begins (in C# the host's button sends it)", nxt, "automation", None, ask, [c_act], f"{src}:{sel}; POST /next runs the gear"),
        ("Spelare", "started", "next round begins", nxt, "automation", None, ask, [c_act], f"{src}:{sel}"),
        ("Värd", "ended", "game has ended", end, "automation", None, "Slutställning", [], f"{src}:{sel}"),
        ("Spelare", "ended", "game has ended", end, "automation", None, "Slutställning", [], f"{src}:{sel}"),
    ]
    return r


def lean_answer(lean, persona, phase, slice_, sender, prev):
    """(surface or a reason there is none, rendered commands on it with their enablement)."""
    cell = cell_of(lean, persona, "Game", phase)
    by_name = {s["name"]: s for s in cell["surfaces"]}

    def offered(name):
        s = by_name[name]
        return [o["name"] + ("" if o["enablement"]["state"] in ("enabled", "silent") else f" ({o['enablement']['state']}: {', '.join(o['enablement']['rejections'])})")
                for o in s["commands"] if o["rendered"]]

    if sender == "navigation":
        return "(no event leads here: navigation)", []
    move = next((m for m in cell["selection"] if m["slice"] == slice_), None)
    if move is None:
        return "(no surface of the cell composes the slice's terminal view)", []
    want = {"self": "own", "peer": "own", "other": "other", "automation": "automation"}[sender]
    if want not in move["how"]:
        if sender == "self":
            return f"(cannot happen: the slice's command is withheld from {persona})", []
        return f"(slice is {'/'.join(move['how'])} for {persona}, not {want})", []
    if sender == "peer":
        return prev, offered(prev)
    return move["surface"], offered(move["surface"])


def level2(doc, lean, out):
    out.append(f"### {doc}\n")
    out.append("| # | persona | phase | situation | C# surface | C# commands | Lean surface | Lean rendered commands | same | cause | C# source |")
    out.append("|---|---|---|---|---|---|---|---|---|---|---|")
    n = surface_diff = command_diff = 0
    causes = {}
    for i, (persona, phase, text, slice_, sender, prev, cs_surface, cs_cmds, source) in enumerate(rows(doc), 1):
        surface, cmds = lean_answer(lean, persona, phase, slice_, sender, prev)
        plain = [c.split(" (")[0] for c in cmds]
        s_ok = surface == cs_surface or sender == "navigation"
        c_ok = plain == cs_cmds or sender == "navigation"
        n += 1
        surface_diff += not s_ok
        command_diff += not c_ok
        verdict = "yes" if s_ok and c_ok else ("surface" if not s_ok else "") + (" commands" if not c_ok else "")
        # why: C# offers nothing where Lean renders a command = hidden by state; anything else on these rows = the role clause
        cause = "" if s_ok and c_ok else ("state" if s_ok and not cs_cmds and plain else "role")
        causes[cause] = causes.get(cause, 0) + 1
        out.append(f"| {i} | {persona} | {phase} | {text} | {cs_surface} | {', '.join(cs_cmds) or '-'} | {surface} | {', '.join(cmds) or '-'} | {verdict.strip()} | {cause} | {source} |")
    out.append("")
    differing = n - causes.get("", 0)
    out.append(f"{n} situations; {differing} differ (surface in {surface_diff}, commands in {command_diff}); by cause: role clause {causes.get('role', 0)}, hidden by state {causes.get('state', 0)}.")
    out.append("")
    return n, differing, causes.get("role", 0), causes.get("state", 0)


def main():
    out = ["# S4 differential comparison (generated by compare.py)\n", "## L1: the released packages (parser, model, linter) against the Lean loader and resolver\n"]
    totals = []
    for doc in DOCS:
        lean, cs = load(doc)
        totals.append((doc,) + level1(doc, lean, cs, out))
    out.append("## L2: the hand-written selectors against the Lean selection\n")
    l2 = []
    for doc in DOCS[:3]:
        lean, _ = load(doc)
        l2.append((doc,) + level2(doc, lean, out))
    open("out/compare.md", "w", encoding="utf-8").write("\n".join(out) + "\n")
    for doc, checked, diffs in totals:
        print(f"L1 {doc}: {checked} facts, {diffs} differ")
    for doc, n, d, role, state in l2:
        print(f"L2 {doc}: {n} situations, {d} differ (role clause {role}, hidden by state {state})")


if __name__ == "__main__":
    main()
