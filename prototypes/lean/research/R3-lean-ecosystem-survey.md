> Web survey of the Lean ecosystem and alternatives, dated 2026-12-19. Claims marked UNVERIFIED and all benchmark figures were not checked by anyone else on the team.

# Lean 4 for em/xm: capability and precedent survey (2026-12-19)

Lean fits as an offline checker or reference model for em/xm; there is no production-grade route for running Lean logic inside the .NET request path. Claims carry a URL and source date. "Local" means I measured it on this machine with Lean 4.36.0 (`x86_64-w64-windows-gnu`) in the scratchpad; nothing in the repo was touched.

## A. Embedded DSLs in Lean 4

- **Mechanisms.** `declare_syntax_cat` plus `syntax` extend the parser, `macro_rules` rewrites syntax to syntax, and `elab`/`@[command_elab]` gives custom commands that add declarations (https://leanprover-community.github.io/lean4-metaprogramming-book/main/05_syntax.html; https://lean-lang.org/documentation/examples/balanced-parens).
- **In-core example.** Lean 4.36.0 (2026-11-16) added `Lean.Html` with `html%{ <div>{content}</div> }`, automatic escaping and malformed-HTML detection (https://lean-lang.org/doc/reference/latest/releases/v4.36.0/).
- **Verso.** Its markup is "an alternative concrete syntax for Lean itself, so Verso documents are just Lean files"; the Lean reference manual is written in it (https://github.com/leanprover/verso).
- **Closest precedent to em/xm: Strata DDM (AWS).** A `#dialect` block declares categories, operators and types; `#strata_gen` generates the Lean inductive AST plus `toAst`/`ofAst`; programs serialize to Amazon Ion. The manual says .NET-based languages will be supported "in a future release", so not today (https://strata-org.github.io/Strata/ddm/html-single; repo pushed 2026-12-18, "under active development, and there may be breaking changes").
- **Other embedded DSLs.**
  - Veil: transition-system DSL (https://github.com/verse-lab/veil).
  - Verity: `verity_contract` macro elaborating to a deep-embedded `CompilationModel` (https://github.com/lfglabs-dev/verity).
  - Velvet on Loom: Dafny-style verifier as a shallow monadic embedding, POPL 2026 (https://github.com/verse-lab/velvet).
  - DSLean: bidirectional Lean-to-external-DSL translation (https://arxiv.org/abs/2602.18657, 2026-02-20).
- **Deep vs shallow as practiced.** Cedar models its AST as plain Lean inductives and leaves the parser in Rust: parsers are "not modeled in Lean because there is currently no library support for parser generators" (https://arxiv.org/html/2407.01688v1, 2024). Compilers that must emit another language use deep embeddings (Verity, Strata).
- **Error messages and editor support for custom syntax: UNVERIFIED.** I found no primary source assessing quality. Highlighting, hover and go-to-definition come from the language server, not a grammar file (https://github.com/leanprover/vscode-lean4).
- **Business or spec DSLs.** I found none for workflows, deciders or event models. That is a negative search result, not proof of absence.

## B. Lean as a data/IO language

- **JSON.** `Lean.Json` with `deriving FromJson, ToJson` is in core (https://lean-lang.org/doc/reference/latest/Lean-as-a-Library/JSON/); 4.36.0 made the parser reject duplicate keys. Local: a derived structure round-trips correctly.
- **YAML.** There is no official library.
  - L4YAML (NASA JPL) is the most serious: YAML 1.2.2, no `partial def`/`axiom`/`sorry` in the core, and a claimed 100% on yaml-test-suite (308 event streams, 279 JSON oracles).
  - It is young (created 2026-04-19, 14 stars), documents Linux/glibc only, and says "Lean's toolchain is not musl-compatible" (https://github.com/nasa-jpl/L4YAML).
  - Other Lean YAML repos have 0 to 1 stars (GitHub search, 2026-12-19).
- **Executables (local, Windows 11).**

| Program | Clean build | Size | Warm start |
|---|---|---|---|
| No-import hello | 3 to 4 s | 5.06 MB | about 0.09 s (0.36 s via `lake exe`) |
| Same plus `import Lean.Data.Json` | about 40 s | 111.9 MB | 0.5 to 0.8 s |

  - First run of the 112 MB exe took 13.3 s; my guess is antivirus scanning.
  - JSON lives under `Lean.*`, so static linking pulls in much of the compiler. Older Zulip reports say the same (60 MB, 2023-11: https://leanprover-community.github.io/archive/stream/270676-lean4/topic/Large.20binary.20sizes.html).
- **Windows.** x86-64 Windows 10/11 is Tier 1 (https://lean-lang.org/doc/reference/latest/platforms/).
  - Local: elan runs from a home path containing "é", and a project in a directory named `räksmörgås` built and ran.
  - One default-template build failed with a log I did not capture; an identical rerun succeeded. Treat that as unexplained.
  - Open issues: long paths (https://github.com/leanprover/lean4/issues/16931, 2026-12-02), `lake comparator` on Windows (#16866, 2026-11-28), no arm64 Windows release (#14328).
  - The toolchain is 3.2 GB on disk.
- **Build times without Mathlib** beyond these toy programs: UNVERIFIED.

## C. Getting Lean logic into a .NET system

| Route | Real status |
|---|---|
| (i) FFI / C ABI | Works, but not production-grade for .NET |
| (ii) WebAssembly | Not official; one young community compiler |
| (iii) Lean to C#/F#/JS transpiler | Does not exist |
| (iv) Lean executable as CLI or sidecar | The only boring route |
| (v) Lean program that prints C# source | Viable today; correctness is yours to establish |

**(i) FFI.**
- `@[export]` plus a shared library is the documented mechanism, but: "The current interface was designed for internal use in Lean and should be considered unstable" (https://lean-lang.org/doc/reference/latest/Run-Time-Code/Foreign-Function-Interface/).
- The host must run module initializers once and call `lean_initialize_thread()` on every thread Lean did not spawn. For an ASP.NET thread pool that is a real constraint (my inference).
- Production-adjacent users:
  - Cedar's Rust harness (`cedar-lean-ffi`) marshals via protobuf and links `libleanshared.so` dynamically, with Linux x86_64 instructions only (https://github.com/cedar-policy/cedar-spec/tree/main/cedar-lean-ffi).
  - `lean-rs` is at 0.17.0 (https://docs.rs/lean-rs).
  - L4YAML ships C, Python and Rust bindings.
- No C# binding exists that I could find. The GitHub search returned only Tenet, a .NET reimplementation of the Lean kernel, which is a proof checker and not a bridge (https://github.com/keithadler/tenet).
- The FRO's stated priority is Python ("Nerodia"), not .NET (https://lean-lang.org/fro/roadmap/y4-1, Sept 2026 to Feb 2027).
- On Windows, a maintainer says FFI "should work as expected on all supported platforms"; a user who got it working reported "a lot of complications" (Zulip, 2025-08/09: https://leanprover-community.github.io/archive/stream/113489-new-members/topic/does.20leans.20ffi.20only.20work.20on.20Linux.3F.html).
- The official reverse-FFI example now lives at `tests/lake/examples/reverse-ffi`; the path the docs link to returns 404.
- Containers need glibc 2.26+, so not Alpine.

**(ii) WebAssembly.**
- It is absent from the platform tiers and the Year 4 roadmap.
- Zulip reports say 4.15.0 was the last release with a WASM asset. That is search-result level only; I did not open the thread.
- Lasm (community) compiles Lean to wasm, including a WASI target for wasmtime. It is at 0.11.0, was created 2026-09-23, and "requires Lean 4.35.0 exactly" (https://github.com/Millillion/lasm), so it does not match the installed 4.36.0.
- Hosting its output in .NET is untested.

**(iii) Transpilers.**
- The new compiler pipeline was completed in 4.30.0 (2026-05-26) with C emission ported to LCNF; the notes say nothing about pluggable backends (https://lean-lang.org/doc/reference/latest/releases/v4.30.0/).
- Lean emits C (LLVM optional). A community JS fork exists; its status is UNVERIFIED.

**(iv) CLI or sidecar.**
- Start-up cost is in the table in B.
- It fits em well, because the generator is a build step.
- It fits xm poorly: request-time interpretation would need a long-lived sidecar, and I did not survey Lean HTTP or IPC libraries.

**(v) Lean as generator.**
- This is what Verity (emits Yul) and Strata do.
- Nothing proves the emitted C# correct unless you model C# semantics.

## D. Verification style that fits

All results below are local, on 4.36.0, with no Mathlib. Times include about 1 s of Lean start-up.

- **`omega`.** Proved `-10 ≤ roundScore` and `roundScore ≤ 100` (under 0..100 bounds) for the CLAUDE.md scoring formula. Axioms: `[propext, Quot.sound]`.
- **`grind`.** Proved the lower bound, adding `Classical.choice`. The docs say it produces ordinary proof terms, needs no Mathlib, and is "not designed for goals whose search space explodes combinatorially" (https://lean-lang.org/doc/reference/latest/The--grind--tactic/).
- **`decide` on a small phase machine.** A 4-phase, 4-command machine with "no dead ends except terminal" and "finished reachable within 3 steps" checked in 3.0 s total. Axioms: `[propext]`.
- **`decide` on medium data.** Bounded reachability over an N-state ring:

| Tactic | N=10 | N=30 | N=60 | N=120 | N=400 |
|---|---|---|---|---|---|
| `decide` (default depth) | fails: "maximum recursion depth" | fails | fails | not run | not run |
| `decide` (raised `maxRecDepth`) | 1.0 s | 2.4 s | 56 s | not run | not run |
| `decide +kernel` | not run | 3.4 s | 64 s (raised depth) | over 180 s | not run |
| `native_decide` | not run | not run | not run | 1.4 s | 1.3 s |

  - Kernel `decide` is fine for tens of states and unusable for hundreds.
  - Well-founded recursion makes it worse, because such definitions are irreducible by default (Zulip, search-result level).
- **`native_decide` and trust.** Since February 2026 (PR #12217) it asserts a per-use axiom, shown locally as `t._native.native_decide.ax_1_1`; the `ofReduceBool`/`trustCompiler` machinery is deprecated (https://leanprover-community.github.io/archive/stream/270676-lean4/topic/Heads.20up.3A.20changes.20to.20native_decide.20(and.20bv_decide).html). It trusts the compiler and every `implemented_by`/`extern`.
- **Audit.** `#print axioms`; anything beyond `propext`, `Classical.choice`, `Quot.sound` needs justification. `lake comparator --paranoid` is for adversarial settings (https://lean-lang.org/doc/reference/latest/ValidatingProofs/).
- **Other tools.**
  - `#guard` works for spec examples (local).
  - Plausible gives property testing with `deriving Arbitrary` (https://github.com/leanprover-community/plausible, pushed 2026-12-19).
  - `bv_decide` gained uninterpreted functions in 4.36.
  - `requires`/`ensures`/`throws` contracts on `def` are proved by `vcgen` but marked experimental (https://lean-lang.org/doc/api/Lean/Elab/Tactic/Do/Contract.html).

## E. Precedents

**Executable Lean spec plus differential testing**

- **Cedar (AWS).** This is the pattern closest to "Lean model beside a hand-written C# decider".
  - Size: 1,673 lines of Lean model, 5,714 of proofs, 24,915 of Rust (search summary of the same paper).
  - Speed: all proofs check in about 3 minutes; the Lean authorizer runs at a median 6 µs against Rust's 10 µs.
  - Bugs: proofs found 4, differential and property testing found 21; an appendix lists 11 bugs differential testing missed.
  - Not verified: the parser and the Rust code itself (https://arxiv.org/html/2407.01688v1).
  - Person-months are not reported.
  - Per de Moura's ETAPS talk (2026-04-15): about 100M differential tests nightly, and Cedar migrated from Dafny to Lean (https://leodemoura.github.io/static/etaps-industry-2026/).
- **SampCert (AWS).** 12,000+ lines of proof, deployed in Clean Rooms (same talk).

**State machines and transition systems**

- **Veil 2.0.** DSL in Lean with SMT, `#model_check`, `#temporal_check` and simulation; 16 protocol case studies. Prebuilt artifacts are Linux x86-64 and macOS ARM64 only; Windows is not mentioned (https://github.com/verse-lab/veil, pushed 2026-12-16).
- **LeanMachines.** Event-B-style refinement; 40 stars (https://github.com/lean-machines-central/lean-machines).
- **Quint.** Its README lists a Lean backend and Veil integration (https://github.com/quint-co/quint).
- None targets business workflows or deciders.
- Nearest game example: a Pokémon TCG metagame analysis with 2,627 theorems, "primarily `native_decide`" (https://arxiv.org/abs/2607.08692, 2026-07-09).

**Compilers and "factory" pipelines**

- **Verity.** Lean EDSL to Yul with a three-layer semantics-preservation proof, "0 axioms and no sorry"; `solc` is trusted. No production use is stated.
- **Axon.** Verified compiler where "all code and proofs were written in Lean by Claude Code" (https://arxiv.org/abs/2605.01660, 2026-05-03).
- **Waimea (AWS).** About 200,000 lines of Lean for a Trainium compiler (de Moura talk).
- **Fiat Cryptography (Coq).** The mature factory precedent: emits C, Rust, Go and Zig, and is used in Chrome, Firefox, the Linux kernel and Go (https://github.com/mit-plv/fiat-crypto).

**UI and navigation models**

- TLA+/TLC on single-page-app workflows, checking reachability and liveness; it found a wrong invariant (Zhang, 2020: https://ar5iv.arxiv.org/html/2005.05627).
- IVY Workbench on NuSMV for interactive devices such as infusion pumps (Campos and Harrison: https://www.di.uminho.pt/~jfc/publications/thms-paper-author_version.pdf; search-result level).
- I found none in Lean.

**Other 2025-2026 developments**

- **Aeneas.** Microsoft released verified SymCrypt ML-KEM and SHA-3 (https://www.microsoft.com/en-us/research/blog/verifying-rust-cryptography-in-symcrypt-from-standards-to-code/).
- **DeepMind `formal-papers`** (2026-12-05, about 25,000 papers).
  - Conventions: `warn.sorry = true` plus `warningAsError = true`, a `lake exe axioms` audit, and axioms recorded per paper.
  - Caveat: statements can "misstate, oversimplify, specialize" (https://github.com/google-deepmind/formal-papers).

## F. AI-written Lean

- **Benchmarks.**
  - Vericoding: 27% Lean, 44% Verus, 82% Dafny with off-the-shelf LLMs (https://arxiv.org/abs/2509.22908, 2025-09-26).
  - VERINA: o3 reached 4.9% proof success (https://arxiv.org/abs/2505.23135).
  - CLEVER: 1 of 161 end-to-end.
  - Vero: the best agent solved 24 of 43 repository-level instances (https://arxiv.org/abs/2608.13522, revised 2026-12-11).
  - De Moura's talk reports Aristotle at "96.8% on Verina (160/189)". Those figures do not agree (160/189 is 84.7%), so treat it as UNVERIFIED.
- **Counter-evidence at scale.** A 39,000-line Move borrow-checker metatheory was built in 27 working days with Claude, with zero axioms and zero `sorry` (same talk).
- **Tooling.**
  - lean-lsp-mcp (https://github.com/oOo0oOo/lean-lsp-mcp).
  - lean4-skills, which keeps declaration headers immutable while proving (https://github.com/cameronfreer/lean4-skills).
  - Lean Beam ships in the 4.36 Linux and macOS toolchains only; "Windows native builds are experimental" (https://github.com/ejgallego/lean-beam).
- **What goes badly.**
  - Agents weaken statements, add axioms, or reach for `native_decide`.
  - Agents trust tool output: with fabricated error reports, models kept correct proofs 2 of 41 times versus 40 of 42 without (https://arxiv.org/abs/2612.02471, 2026-11-10).
- **What goes well.** Fast builds, frozen statements, an axiom gate in CI, and the checker as the only judge.

## G. Alternatives for this use

| Tool | Proves or checks | Bridge to .NET | Toolchain weight | LLM agents |
|---|---|---|---|---|
| Lean 4 | Anything stated; kernel-checked; finite checks by `decide` | None native: CLI, unstable C FFI, or printed C# | 3.2 GB; Windows Tier 1 | Weakest on code benchmarks (27%); best-resourced tooling |
| Dafny | Pre/postconditions and invariants via Z3 | Native: compiles to C#; `DafnyRuntime` on NuGet | .NET tool plus Z3 | Best (82%) |
| F* | Dependent and refinement types, SMT | `--codegen FSharp` exists; maturity UNVERIFIED | Heavy; v2026.12.06 | UNVERIFIED |
| F# + FsCheck | Sampled properties only | Native | Trivial | Strong (general knowledge) |
| TLA+/TLC | Exhaustive safety and liveness on finite models | None; traces as tests | JVM | Good (general knowledge) |
| Quint | Same family, with types, REPL and simulator | ITF traces; replay harness is Rust-only | npm | Ships agent skills; Thoughtworks Radar "Assess", Nov 2026 |
| Alloy 6 | Bounded relational and temporal logic | None | JVM; 6.2.0 (2025-01-09) | UNVERIFIED |
| P | State machines, interleavings | Built on .NET; models, not production code | .NET + JDK + Maven | MCP server with 27 tools (https://github.com/p-org/P) |
| Stateright | Explicit-state checking | Rust only | Cargo | UNVERIFIED |
| C# analyzers | Structural rules, exhaustiveness | Native (already in use) | None | Strong |

- **Dafny and a verified decider.** A Dafny `decide`/`evolve` would compile to C# using `BigInteger`, `Dafny.ISequence<T>` and generated datatype classes, so an adapter layer is needed (https://dafny.org/latest/DafnyRef/integration-cs/IntegrationCS).
- **Dafny in production.** The AWS Encryption SDK for .NET is Dafny compiled to C# (https://docs.aws.amazon.com/encryption-sdk/latest/developer-guide/dot-net.html). The "AWS authorization engine in Dafny" claim is UNVERIFIED (search snippet only).
- **Dafny release cadence.** The latest stable is still v4.11.0 (2025-08-25); nightlies run to 2026-12-18 (GitHub API).
- **Where Lean is best.**
  - Hosting the DSL and its meta-theory in one language.
  - Proving properties of the generator itself.
  - Kernel-checked finite checks with an auditable axiom list.
- **Where it is not.**
  - Producing verified C#: Dafny.
  - Reachability and no-dead-end checks over xm surfaces: TLC, Quint or Alloy take less effort, and so does a plain C# graph walk over the YAML.
  - Anything in the request path.

## H. Facts most likely to change the decision

1. There is no Lean-to-.NET path that is production-grade: no C# backend, no C# binding, and an FFI documented as "unstable". Lean stays offline, as checker or generator, or behind a process boundary.
2. Dafny compiles to C# and scores 82% against Lean's 27% on the vericoding benchmark. For a verified decider on .NET it is the direct competitor.
3. The Cedar pattern (small Lean model, differential tests against production code) is proven. Testing found 21 bugs to the proofs' 4, and the parser stayed outside Lean.
4. Importing `Lean.Data.Json` turns a 5 MB, 0.09 s executable into 112 MB and 0.5 to 0.8 s on this machine. That is fine for a build step and poor for per-request use.
5. Kernel `decide` handled a 4-phase machine in 3 s and choked between 60 and 120 states. `native_decide` scales but adds a compiler-trust axiom per use.
6. Windows is Tier 1 and non-ASCII paths worked here, but Lean Beam and Veil's prebuilt artifacts are Linux/macOS only, and long paths and `lake comparator` have open Windows issues.
7. No Lean precedent exists for event-sourced deciders, business workflows or UI navigation models. The team would be first. Formally checked UI navigation precedents use TLA+ and NuSMV.
8. YAML in Lean means an eight-month-old, 14-star library; JSON is in core.

Probe files are in `C:\Users\MARTIN~1\AppData\Local\Temp\claude\C--code-GitHub-kvissig-se\58e3d231-c7f9-4012-a532-b21936858bf6\scratchpad\leanprobe` and `...\scratchpad\leandecide`.
