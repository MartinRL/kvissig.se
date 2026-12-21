"""S3 driver: run the Lean compiler on the three specs and hold it to the Roslyn reference.

Usage (from this folder, after `lake build`):  python measure.py
Everything it writes goes under out/. The definitions it applies are in MEASURE.md.
"""
import difflib
import json
import re
import statistics
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[2]
EXE = HERE / ".lake" / "build" / "bin" / ("em-emit.exe" if sys.platform == "win32" else "em-emit")
REF_SUBDIR = Path("Emlang.Generators") / "Emlang.Generators.EmlangRecordsGenerator"
FILES = ["Commands.g.cs", "Events.g.cs", "Errors.g.cs", "Decider.g.cs"]
RUNS = 7


def targets():
    """The EmitTarget facts, read from the csproj wiring (no table of specs in this script)."""
    for csproj in sorted((REPO / "src").glob("*.Domain/*.Domain.csproj")):
        root = ET.parse(csproj).getroot()
        for item in root.iter("AdditionalFiles"):
            prefix = item.get("EmlangPrefix")
            if not prefix:
                continue
            spec = (csproj.parent / item.get("Include").replace("\\", "/")).resolve()
            namespace = item.get("EmlangNamespace") or root.findtext(".//RootNamespace") or csproj.stem
            yield spec, namespace, prefix


def timed(command):
    start = time.perf_counter()
    done = subprocess.run(command, capture_output=True, text=True)
    elapsed = (time.perf_counter() - start) * 1000
    if done.returncode != 0:
        raise SystemExit(f"{command}: exit {done.returncode}\n{done.stdout}{done.stderr}")
    return elapsed, done.stderr


def differing_lines(ours, ref):
    """Lines of the reference replaced or deleted, plus lines inserted, line ends kept."""
    a, b = ref.splitlines(keepends=True), ours.splitlines(keepends=True)
    count = 0
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if tag != "equal":
            count += max(i2 - i1, j2 - j1)
    return count


def describe(data):
    bom = data.startswith(b"\xef\xbb\xbf")
    crlf = data.count(b"\r\n")
    lf = data.count(b"\n") - crlf
    return f"{'BOM' if bom else 'no BOM'}, {'CRLF' if crlf and not lf else 'LF' if lf and not crlf else 'mixed'}"


def normal(data):
    return data.removeprefix(b"\xef\xbb\xbf").replace(b"\r\n", b"\n")


def main():
    rows, times, warnings = [], [], []
    for spec, namespace, prefix in targets():
        slug = spec.name.removesuffix(".em.yaml")
        wire = HERE / "out" / "json" / f"{slug}.json"
        wire.parent.mkdir(parents=True, exist_ok=True)
        yaml_ms = [timed([sys.executable, str(HERE / "yaml2json.py"), str(spec), str(wire)])[0] for _ in range(RUNS)]
        variants = {"bom": ["--bom"], "nobom": [], "lf": ["--lf"]}
        emit_ms = []
        for variant, flags in variants.items():
            out = HERE / "out" / "lean" / slug / variant
            command = [str(EXE), str(wire), str(out), namespace, prefix, spec.name, *flags]
            for _ in range(RUNS if variant == "bom" else 1):
                elapsed, stderr = timed(command)
                if variant == "bom":
                    emit_ms.append(elapsed)
            if stderr.strip():
                warnings.append(f"{slug}: {stderr.strip()}")
        times.append({"spec": slug, "yaml2json_ms_median": round(statistics.median(yaml_ms), 1),
                      "em_emit_ms_median": round(statistics.median(emit_ms), 1),
                      "em_emit_ms_min": round(min(emit_ms), 1)})
        for file in FILES:
            ref = (HERE / "out" / "ref" / slug / REF_SUBDIR / file).read_bytes()
            row = {"spec": slug, "file": file, "ref_bytes": len(ref), "ref_form": describe(ref),
                   "ref_lines": len(ref.splitlines())}
            for variant in variants:
                ours = (HERE / "out" / "lean" / slug / variant / file).read_bytes()
                row[variant] = {"identical": ours == ref, "bytes": len(ours),
                                "differing_lines": differing_lines(ours, ref),
                                "identical_modulo_bom_and_line_ends": normal(ours) == normal(ref)}
            rows.append(row)

    (HERE / "out" / "measure.json").write_text(json.dumps({"equality": rows, "times": times, "warnings": warnings}, indent=2))
    print("| Spec | File | Ref bytes | Ref form | `--bom` identical | no BOM: differing lines | `--lf`: differing lines / of | equal modulo BOM and line ends |")
    print("| --- | --- | --- | --- | --- | --- | --- | --- |")
    for r in rows:
        yes = lambda b: "yes" if b else "NO"
        print(f"| {r['spec']} | {r['file']} | {r['ref_bytes']} | {r['ref_form']} | {yes(r['bom']['identical'])}"
              f"{'' if r['bom']['identical'] else ' (' + str(r['bom']['differing_lines']) + ' lines)'} | "
              f"{r['nobom']['differing_lines']} | {r['lf']['differing_lines']} / {r['ref_lines']} | "
              f"{yes(r['lf']['identical_modulo_bom_and_line_ends'] and r['nobom']['identical_modulo_bom_and_line_ends'])} |")
    print()
    print("| Spec | yaml2json.py ms (median of 7) | em-emit ms (median of 7) | em-emit ms (min) |")
    print("| --- | --- | --- | --- |")
    for t in times:
        print(f"| {t['spec']} | {t['yaml2json_ms_median']} | {t['em_emit_ms_median']} | {t['em_emit_ms_min']} |")
    for w in warnings:
        print("warning:", w)


def sizes():
    """Physical lines and code lines (non-blank, not comment-only) of both sides."""
    def count(path):
        physical = code = 0
        block = False
        for line in path.read_text(encoding="utf-8").splitlines():
            physical += 1
            text = line.strip()
            if block:
                block = "-/" not in text and '"""' not in text
                continue
            if not text or text.startswith(("//", "--", "#")):
                continue
            if text.startswith(("/-", '"""')):
                closer = "-/" if text.startswith("/-") else '"""'
                block = closer not in text[3:]
                continue
            code += 1
        return physical, code

    gen = REPO / "src" / "Emlang.Generators"
    groups = {
        "Lean": [HERE / "EmEmit" / "Model.lean", HERE / "EmEmit" / "Read.lean", HERE / "EmEmit" / "Emit.lean",
                 HERE / "Main.lean", HERE / "yaml2json.py"],
        "C#": [gen / "CodeGen" / "SpecModel.cs", gen / "CodeGen" / "SurfaceEmitter.cs", gen / "CodeGen" / "DeciderEmitter.cs",
               gen / "CodeGen" / "EmitTarget.cs", gen / "EmlangRecordsGenerator.cs"],
        "Lean proofs (not in the ratio)": [HERE / "EmEmit" / "Proofs.lean"],
        "C# tests of the same emitters (not in the ratio)": [
            REPO / "src" / "Emlang.Generators.Tests" / name
            for name in ["SpecModelTests.cs", "SurfaceEmitterTests.cs", "SurfaceComparer.cs", "SurfaceComparerTests.cs",
                         "CodeSurface.cs", "DeciderEmitterTests.cs", "Fixture.cs"]],
    }
    totals = {}
    print("| Side | File | Physical lines | Code lines |")
    print("| --- | --- | --- | --- |")
    for side, paths in groups.items():
        total = [0, 0]
        for path in paths:
            physical, code = count(path)
            total[0] += physical
            total[1] += code
            print(f"| {side} | {path.name} | {physical} | {code} |")
        print(f"| {side} | **total** | **{total[0]}** | **{total[1]}** |")
        totals[side] = total
    print()
    print(f"Lean / C# physical: {totals['Lean'][0] / totals['C#'][0]:.2f}   code: {totals['Lean'][1] / totals['C#'][1]:.2f}")


if __name__ == "__main__":
    sizes() if sys.argv[1:] == ["sizes"] else main()
