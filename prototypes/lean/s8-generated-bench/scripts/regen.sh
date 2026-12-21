#!/usr/bin/env bash
# Generate every generated Lean file of S8 from the reference copies of the documents, with
# the em CLI built from the language repository (never the installed one).
#
#   scripts/regen.sh           write the files
#   scripts/regen.sh --check   write nothing; say whether the files on disk are byte for byte
#                              what the tool writes now (the check that nobody edited them)
#
# Run from the folder of the spike.
set -u
EM="dotnet /c/code/GitHub/xmlang/src/emlang/Emlang.Cli/bin/Debug/net10.0/Emlang.Cli.dll -c out/refsrc/.emlang.yaml"
REF=out/refsrc
status=0

gen() { # <target file> <em lean arguments...>
  target=$1; shift
  if [ "${CHECK:-}" = 1 ]; then
    tmp=$(mktemp)
    $EM lean "$@" -o "$tmp" 2>/dev/null
    if cmp -s "$tmp" "$target"; then echo "same      $target ($(sha256sum < "$target" | cut -c1-16))"
    else echo "DIFFERENT $target"; status=1; fi
    rm -f "$tmp"
  else
    $EM lean "$@" -o "$target" && echo "wrote     $target ($(wc -l < "$target") lines)"
  fi
}

[ "${1:-}" = "--check" ] && CHECK=1
gen S8/BlindBudet/Spec.lean        $REF/specs/blindbudet.em.yaml --namespace BlindBudet --notation S8.Em.Notation
gen S8/BlindBudet/Invariants.lean  $REF/xmlang/corpus-blindbudet.em.yaml --invariants --namespace BlindBudet --import S8.BlindBudet.Decider
gen S8/LobAp/Spec.lean             $REF/xmlang/lob-ap.em.yaml --namespace LobAp --notation S8.Em.Notation
# The fixture of the tool's own tests in the language repository (written for S8, so no reference copy):
# the text pinned there, with this project's notation module in its import line.
gen S8/Small/Spec.lean             /c/code/GitHub/xmlang/tests/Emlang.Tests/fixtures/lean-small.em.yaml --namespace Small --notation S8.Em.Notation
exit $status
