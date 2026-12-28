---
type: moc
tags: [moc, module]
---

# Pudu Module Map

- [[Core Keyed Operations]] — closed map/set and word-map operation tags (#810).
- [[Pudu Tuple Part]] — the names a tuple's parts are read by, shared by the checker, evaluator, loop engine, native lowering and completion (#1408).
- [[Core Text Operations]] — closed text operation tags (#853).
- [[Core Byte Operations]] — closed byte-sequence operation tags (#846).
- [[Core Closure Identities]] — closure identities shared by lowering and emission (#846).

- [[Derive Record Residualizer]] · [[Derive Residual State]] · [[Derive Reflection Facts]] · [[Compile Time Limits]] — bounded shape residualization.

- [[Derive Field Callbacks]] · [[Derive Residual Context]] · [[Derive Expansion Output]] — build/collect unrolling, shared residual state and `pudu expand`.
- [[Derive Member Names]] · [[Derive Written Value]] — member names unique among siblings, and the value a `Field` attribute writes.

- [[Derive Catalogue]] · [[Validated Derive Definitions]] · [[Derive Target Application]] — canonical requests, generic admission and actual target arguments.

- [[Pudu CLI]] — the `pudu` executable and its exit-status contract.
- [[Pudu CLI Init]] — additive, staged, typed creation of canonical projects.
- [[Pudu CLI Lint]] — project discovery, suppression, output, atomic safe fixes, and lint status.
- [[Pudu Lint]] — typed linear analysis and source-verified safe edits.
- [[Pudu Lint Config]] — closed project and source suppression policy.
- [[Pudu Lint Security]] — syntax-only secret-literal and blanket-unsafe concerns (`W7102`, `W7103`).
- [[Pudu Lint Constants]] — lint codes, secret word tables and the literal length floor.
- [[Cache Persist]] — the compact binary form stored products are written in, with deferred parts.
- [[Cache Pack]] — the products carried in one file beside a library, read by table and entry on demand.
- [[Source]] — immutable source identity, cached scalar length, positions, and spans.
- [[Diagnostic Model]] — phase-independent structured diagnostics, deterministic ordering, and error gating.
- [[Integer Literal]] — shared arbitrary-precision integer decoding, suffix vocabulary, and concrete-type fit laws.
- [[Language Server]] — answers an editor about an open program, over the protocol, using the ordinary compile.
- [[Format]] — the one committed style, applied from the token stream so it can only move whitespace.
- [[Decimal Literal]] — the exact base-ten number: coefficient and scale, exact arithmetic, exact-or-error division, and the seven rounding modes.
- [[Float Literal]] — shared floating suffixes, total conversion, overflow detection, and runtime precision normalization.
- [[Compiler Pipeline]] — the fixed lex, parse, resolve, type phase boundary and error gate.
- [[src/Pudu/Compiler/_MOC|Program compiler modules]] — dependency discovery, module graph ordering, and cross-module interface orchestration.
- [[Pudu Core]] — the checked, span-carrying [[Core IR]] module the native backend consumes.
- [[Ownership Marks]] — the settled-syntax move and owned markers both engines read (#1028).
- [[src/Pudu/Backend/_MOC|Backend modules]] — C11 emission, the embedded native runtime, and the bounded toolchain seam.
- [[src/Pudu/Semantic/_MOC|Semantic modules]] — symbols, scopes, the prelude layering, and name resolution.
- [[src/Pudu/Type/_MOC|Type modules]] — type formation, unification, and bidirectional checking.
- [[src/Pudu/Eval/_MOC|Evaluator modules]] — tree-walking execution, runtime values, and bounded control flow.
- [[src/Pudu/Doc/_MOC|Documentation modules]] — the searchable index of what a program declares,
  type-shape search, and the self-contained browser projection.
- [[src/Pudu/Repl/_MOC|REPL modules]] — the `puduci` session, its commands, and its structural outline.
- [[Diagnostic Render]] — human-readable diagnostics with source excerpts and carets.
- [[Diagnostic Arithmetic]] — the one home of checked-arithmetic refusal text, shared by the evaluator, the unboxed loop path and the native runtime.
- [[Diagnostic Evaluation]] — the call-depth (`E7002`) refusal text the interpreter and the native runtime both print.
- Diagnostic Native — the `E6xxx` family: native-subset refusals and toolchain failures.
- [[Pudu CLI]] — the `pudu` executable and its exit-status contract.
- [[Pudu CLI Doctor]] — `pudu doctor --native`: the native platform state, one line per item (#926).
- [[Pudu CLI Prepare]] — `pudu prepare`: compiles the library and named programs and keeps their products beside the library.
- [[Pudu CLI Watch]] — the source watch loop behind `pudu run --watch` and the live run, driven by a plan record (#1202).
- [[Pudu CLI Live]] — `pudu ios run --live` and `pudu android run --live`: the program runs on the developer machine and the screen only draws (#1202).
- [[Pudu CLI Watch Stamps]] — the files a watch sees, and the stamps it last read of each.
- [[Pudu Version]] — Cabal-derived version reporting, language constraints, and semver checking.
- [[Cli RuntimePack]] — the release's musl runtime, fetched, verified, and kept for `pudu build --target`.
- [[Cli ReleaseCatalogue]] — the API reference `pudu release` attaches to a GitHub release as `pudu-api.json`.
- [[Cli Api]] — the schema-2 exported API index behind `pudu api --json`, and the report of `pudu api check`.
- [[Lifecycle Compat]] — classifies differences between two schema-2 indexes as patch, minor, breaking or since-rewritten.
- [[Lifecycle Json]] — the lifecycle fields and summary shared by `pudu api --json`, `pudu doc --json` and hover.
- [[Json Escape]] — the JSON string escaper, at the bottom of the JSON layers.
- [[Version Digest]] — the compile-time digest of the compiler's own sources.
- [[Pudu Bundle]] — self-contained executable packaging, module serialization, and temporary isolation.
- [[src/Pudu/Foreign/_MOC|Foreign modules]] — reaching a library written elsewhere: what may cross, and how a call is carried.
- [[src/Pudu/Frontend/_MOC|Frontend modules]] — lossless lexing, recovery-capable untyped syntax, and the complete first parser slice.

## Referenced by

- [[Derive Graph]] — checked graph elaboration before ordinary interfaces.
- [[Derive Graph Coherence]] — canonical request ownership and typed head overlap.

[[src/_MOC]] · [[Frontend]]

## Mirrored source pages

### Pudu/Cli

- [[Cli Terminate]]
- [[CLI Usage]] — the one table of commands and forms behind the help screen and per-command help (#1275).
- [[Pudu CLI Banner]] — the help screen header and the command sections read from [[CLI Usage]].
- [[Cli Judge]] — per-file judging for `check` and `lint`: verdict lookup, bounded concurrent work, output in file order.


## Numeric method modules (#1218)

- [[Numeric Method Identity]] — the built-in methods of Int and Float64, named once for the checker, evaluator and native lowering.
- [[Eval Builtin Numeric Method]] — applies those methods to values, with overflow refusals and the fixed-digit text.
- [[Lower Kernel Numeric]] — native primitives for the non-kernel numeric methods, with their overflow guards.
- [[Backend Runtime Host Numeric]] — native runtime parts for the non-kernel numeric methods.
- [[Diagnostic Calls]] — the calls a run-time failure passed through, printed innermost first with the entry last.

## Package modules

- [[Package Expand]] — turns a manifest's repository and path dependencies into solver input, one round at a time, with canonical directory identity and cycle errors.
- [[Package Install]] — makes `pudu.lock` and `deps/` match the manifest.
- [[Package Solve]] — chooses one version per package.
- [[Package Workspace]] — the packages of one repository.
- [[Package Project File]] — reads `pudu.toml` and `pudu.lock` as UTF-8, and says so by name when a file is not.
- [[Pudu CLI Workspace Tests]] — which of them `pudu test` runs.
- [[Pudu CLI Test Run]] — runs suites side by side, or answers them from an earlier run.
- [[Package Git]] — the shared git cache, checkouts and locks.
- [[Package GitHubIndex]] — GitHub repositories as a registry.
