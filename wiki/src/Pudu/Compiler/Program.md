---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Program.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.78
depth_status: DEEP
coupling: 6.0
interface_stability: 0.75
tags: [module, deep]
aliases: [Compiler Program]
---

# Compiler Program

## Bundled program boundary (#460)

`compileBundledProgram(cache, path)` retains ordinary root-name validation, graph discovery,
checking and product reuse while selecting [[Compiler Library]]'s isolated context after root
derivation. Ordinary and in-memory compilation keep their existing discovery context.
Resolved Grill Log: select resolution at the invocation boundary; share the complete graph and
cache pipeline, without publishing private roots through the program environment.

## Purpose

Turn one root `.pudu` path into a deterministic, checked module graph without letting filesystem policy leak into name resolution or typing.

## Interface

### Signatures

```haskell
data ProgramResult = ProgramResult
  { programRoot :: !(Maybe ModuleName)
  , programModules :: !(Map ModuleName CompileResult)
  , programSources :: ![Source]
  , programOrder :: ![ModuleName]
  , programDiagnostics :: ![Diagnostic]
  , programContext :: !CompileContext
  }

compileProgram :: FilePath -> IO ProgramResult
rootCompileResult :: ProgramResult -> Maybe CompileResult
sourceRootFor :: FilePath -> ModuleName -> (FilePath, Bool)
compileProgramSourceOver :: Map FilePath Text -> FilePath -> Source -> IO ProgramResult
modulePath :: FilePath -> ModuleName -> FilePath
compileProgramSourceKeeping :: Maybe Text -> Maybe KeptProgram -> Map FilePath Text -> FilePath -> Source -> IO (ProgramResult, Maybe KeptProgram)
```

### Governance

- `compileProgramSourceOver` reads a module whose normalised path is in the overlay from there
  instead of the disk. Paths are still tried in search order, so an overlaid module never shadows
  one an earlier root holds. The command line compiles with an empty overlay; the language server
  passes its open buffers, whose text the disk has not seen.
- `sourceRootFor` is the one rule for where a file-backed program's modules are: the entry path
  with its declared module's segments taken off the end, or the file's directory with `True` when
  the path does not end in the name. The command line and the language server both ask it, so an
  import resolves to the same file in both.

- `compileProgramSource` compiles a root that is already in memory, taking its source root rather than deriving one. The interactive session's buffer is not a file, but its imports still have to reach the modules a compiled program's would, and there is no path to derive the root from.

- A module is looked for in the roots [[Compiler Library]] names, in order: the program's own
  source root, then — for a `Std` module only — the standard library's. The first root that has the
  file wins, so a program can shadow a standard module by declaring it in its own tree.
- A missing `Std` module is reported with help that points at the library, because it is almost
  always a misspelling of a module that exists rather than a file the author forgot to write.

- Only the entry module receives the name of the function whose statements may bind a name again. The
  entry is the root that `finish` compiles with `rootName`; the context it receives keeps its rebind
  setting. Every imported module receives the same context with the rebind setting cleared, so a name
  bound twice in an imported module is refused by the file rule (E2001). The prompt's synthetic function
  is the case that the setting admits.
  Resolved Grill Log (#1296): the rebinding rule is granted to the entry module only. _Rationale:_ an
  imported module is a file, and a file declares a name once in a block; loosening the rule for imports
  would let a shadowed name in a dependency compile where the same text in its own file is refused.
  _Rejected:_ granting the rule to every module of the graph.
- The root source is parsed first. Its declared module name and file suffix determine the source root; `A.B` maps to `A/B.pudu` below that root.
- Imported module names are absolute. Each name maps to one canonical path and each canonical path is read at most once.
- Missing/unreadable imports become `E2014` at the importing path. An unreadable root also becomes `E2014`, against a retained empty source snapshot carrying the requested path. Host `IOException` values never escape the boundary.
- A dependency whose declared module name differs from the path requested for it reports `E2015` at its module header and contributes no interface.
- Dependency order is deterministic and published as `programOrder` for tooling/test evidence. `Data.Graph.stronglyConnComp` classifies cycles and orders SCCs; modules inside an SCC are ordered by canonical module name.
- Cycles are allowed for declaration signatures. Interface skeletons for an SCC are available before bodies in that SCC are checked; no module-scope runtime initialization is introduced.
- The graph compiles through [[Semantic Interface]] and [[Type Interface]]. It never concatenates ASTs or pretends dependency declarations belong to the root module.
- Imported templates, types, refinements and shape-bounded functions are expanded by [[Compiler Program Templates]].
- Diagnostics retain their original source identities and are stable-sorted once across the program.
- `compileProgramCached` reuses stored products from the [[Compiler Cache]]: a module whose text
  was parsed before is not lexed or parsed, and one checked before in a program whose observed modules present the
  same keys is not expanded, resolved, or checked. The observed modules are those [[Compiler Reach]]
  names for it. The compile context is built only when a
  module has to be checked. Reused modules carry no tokens, resolution, types, or documentation,
  so tooling that reads those compiles with `compileProgram`.
- [[Compiler Product Publication]] now applies that execution-only publication
  to cold and cache-disabled cached calls too. `compileProgram` and in-memory
  source/overlay entry points retain full analysis. Cache keys, checking phases,
  diagnostics, source snapshots and graph context remain unchanged.
- Discovery carries the selected product use to [[Compiler Product Publication]].
  An executable frontend drops its tokens as soon as parsing and diagnostic
  admission finish, before the graph retains it. Full analysis retains tokens
  and bypasses frontend cache reuse. All subsequent semantic phases consume
  syntax rather than lossless tokens; documentation remains an analysis product.
- Before checking modules, `finish` materializes diagnostics from frontends that
  did not admit a module. This releases the discovery frontend table as pending
  entries are consumed instead of retaining every token stream for a final map
  difference. Each valid module contributes its frontend findings through its
  compile result exactly once.
- After diagnostics are collected, `finish` passes them through [[Lifecycle Ledger]]'s `explainRemoved` and sorts the result. An unresolved name that a removal ledger lists becomes E3114; no other diagnostic changes. A program with no unresolved-name diagnostic reads no ledger.
- `finish` prepares one [[Type Interface Graph]] from every admitted module's interface and every
  module checks against it, so interface order, collection, and installation happen once per
  program rather than once per module.
- Sources are retained as source snapshots so CLI rendering quotes the snapshot that owns each diagnostic, including failures before a root module name exists; the admitted pure compile context is retained so a REPL load can check later entries against the same interfaces.
- `compileProgram` is the shared filesystem boundary for `pudu check` and [[Repl Session]] loading; the pure single-source [[Compiler Pipeline]] remains available for isolated tools and tests.
- Manifest validation verifies project `pudu.toml` constraints via `manifestVersionDiagnostics`. If `package.language` is incompatible with the compiler's version, `E2090` is reported without compiling modules.
- Each compilation entry creates one invocation-owned `ResolutionContext` before chasing imports. Every
  import in that graph sees the same manifest snapshot, ordered project roots, ordered standard
  library roots, and diagnostic attempted-root descriptions. The context is discarded when the
  invocation returns, so a later compile observes environment, manifest, executable, and filesystem
  changes.
- Successful discoveries remain memoized by module name. Missing-module resolution is memoized
  separately by requested name: repeated imports do not probe the same candidate files again, but
  each importing span still receives its own `E2014` diagnostic.

### Linkage

- **Requires:** [[Compiler Pipeline]], [[Lifecycle Ledger]], [[Semantic Interface]], [[Type Interface]], [[Parser]], [[Source]], [[Diagnostic Model]], [[Syntax Tree]], [[Pudu Version]], [[grammar/pudu]].
- **Consumed by:** [[Pudu CLI]], [[Repl Session]], focused graph tests, and later build/package tooling.

## Algorithm

Loaded graphs pass through [[Derive Graph]] before final interfaces are prepared.
Use elaborated modules for body checking, folding and executable products; use
original loaded sources for content/cache keys. If elaboration has errors,
`rejectFrontend` retains each original syntax product and its own findings while
withholding all executable products, without resolving/checking callers again.
Generated methods reside with their lexical definitions, while their request
ownership was validated before publication. Resolved Grill Log: this ordering
admits generated conditional heads before callers and prevents diagnostic cascades.

Parse the root, derive its source root, construct one [[Compiler Library]] resolution context, then
chase each import name to its canonical `.pudu` path while memoizing loaded frontends and failed
lookups. Build graph nodes from parsed import lists, classify and order them with `stronglyConnComp`,
construct export/interface skeletons for all parsed modules, and compile SCCs in dependency order.
Aggregate every diagnostic by source/span/code/message and expose the root result separately from
the graph map.

## Negative Logic (Prohibited Paths)

- No filesystem reads from resolution, type checking, evaluator dispatch, or interface lookup.
- No basename-only module/type identity, directory-wide scanning, wildcard discovery, current-working-directory fallback after the source root is known, or AST concatenation.
- No runtime linking claim: this slice loads dependency signatures and implementations for static checking, not executable dependency bodies.
- No swallowed IO exception and no error result that later phases treat as a valid module.

## Edge Cases

- A root filename may be supplied by path, but its suffix must still agree with its declared multi-segment module name before dependencies are followed.
- Diamond imports read and parse the shared dependency once.
- A self import is one cyclic SCC and does not recurse forever.
- A missing transitive dependency is reported at the transitive import, not at the root command line.
- An invalid dependency may produce frontend diagnostics, but it exports no interface and cannot cause follow-on type diagnostics in dependents.
- An unreadable root has no module identity, but still returns one `E2014` and its requested-path source snapshot; command-line checking therefore cannot report success for an I/O failure.
- Two modules may import the same missing name. Its candidate paths are probed once, while the
  diagnostic remains attached to both import spans.
- A file, manifest, dependency root, or `PUDU_LIB` value changed after an invocation is visible to
  the next invocation; no resolution state survives a call.

## Depth

DEPTH 0.78 (DEEP). One IO entry point hides source-root derivation, canonical path mapping, memoized dependency discovery, SCC ordering, phase gating, interface orchestration, and program-wide diagnostic ordering.

## Grill Log

- **Q:** Use the same publication for tooling and execution? **A:** Choose the
  explicit product use at the entry point. _Rationale:_ execution cannot retain
  token/doc/type closures merely because the cache was cold. _Rejected:_ cache
  state deciding memory lifetime, incomplete editor facts, or late frontend
  aggregation that keeps processed token streams alive.
- **Q:** Should the resolver open imported files? **A:** No; the program compiler loads sources and passes interfaces inward. _Rationale:_ lexical/name phases stay deterministic and testable over values, while filesystem failures have one owner. _Rejected:_ lazy IO during lookup; global module cache inside the resolver.
- **Q:** How is a module path chosen before manifests exist? **A:** Derive the source root by removing the declared module suffix from the root path, then map every absolute module name below it. _Rationale:_ this implements [[grammar/pudu]]'s manifest-relative invariant without inventing search paths. _Rejected:_ current-directory search; recursive directory scan; several candidate paths.
- **Q:** Why SCCs rather than rejecting every cycle? **A:** [[architecture/SEMANTICS]] admits cycles for signatures. _Rationale:_ interface skeletons break signature cycles without module-load execution. _Rejected:_ naive DFS order; unconditional cycle error; fixed-point body checking.
- **Q:** Should dependency ASTs be merged into the root? **A:** No. _Rationale:_ merging destroys module ownership, privacy, nominal identity, and diagnostic provenance. _Rejected:_ synthetic mega-module; textual inclusion.
- **Q:** Should runtime dependency execution be bundled into issue #29? **A:** No. _Rationale:_ static interface loading closes the reported `E3005`; runtime linking requires a separate value/module environment and conformance gates. _Rejected:_ silently installing dependency bodies into one evaluator frame.
- **Q:** Should resolution state be process-global so every command shares it? **A:** No. _Rationale:_
  a compiler command must observe project and installation changes made between invocations, while
  repeated discovery inside one immutable graph gains nothing from rereading them. _Rejected:_ a
  global manifest cache; timestamp invalidation; rebuilding roots for each import.
- **Q:** Should a memoized missing module suppress later diagnostics? **A:** No. _Rationale:_ the
  expensive fact is that no candidate file resolved; the user-facing fact belongs to every import
  span that requested it. _Rejected:_ storing the first diagnostic; probing again to recreate it.

## Variants

## Compile-time cache dependencies

Before graph fingerprinting, [[Compiler Reach]] computes, for each module, the modules its checked
product can observe: its imports, and the introducers of each bare name it or a reached module
mentions, with the words from [[Compiler Vocabulary]]. [[Compile-Time Dependency Closure]] reports which
modules' expansion or folding reads their imports' text. Those modules contribute full source
fingerprints, including private/ordinary helper bodies; other reached modules contribute their
existing position-free interface keys.
This deliberately permits additional safe misses after source relocation in a
compile-time dependency. It changes neither discovery nor body-checking order.

Resolved Grill Log: frozen constants and generated code observe pure ordinary
calls too. Do not reuse a consumer solely because a helper's public signature
stayed unchanged; no timestamps, direct-callee guess or global state.

- A project manifest later supplies the source root and additional package roots without changing graph or interface semantics.
- Incremental builds may cache frontend/interface fingerprints behind the same deterministic result.

## Lifecycle settings (#1084)

The lifecycle settings are read once per program by `lifecycleSettingsFor` from [[Lifecycle Settings]], in `discoverFrom` after the module walk and before `finish`. The root's source path selects the manifest above it. The settings (accepted features and the release target) are then carried in the compile context, so no module of the program reads the manifest again and every module is judged against one set. A program whose root cannot be read, parsed, or whose module header disagrees with its path uses `noSettings`.

## Template hygiene wiring (#1153)

- `finish` makes each exported template, type and shape-bounded function hygienic for its declaring module before any importer receives it, using [[Template Hygiene]].
- Import-time expansion of exported templates, types, refinements and shape-bounded functions, including the hidden dependency imports that keep an importer's aliases from changing what an export resolves to, is described in [[Compiler Program Templates]].

Resolved Grill Log: rewrite at export rather than resolving template bodies in the declaring module's scope at expansion time. A rewritten name carries its meaning with it, and the import pass only adds the hidden imports. _Rejected:_ requiring every Std.Types caller to import std modules under fixed aliases.

## Kept prompt program (#1273)

`compileProgramSourceKeeping` compiles a root held in memory, given the [[Compiler Program Kept]] of an earlier compile, and returns the result together with the kept program for the next one. Kept modules are reused when [[Compiler Program Kept]] confirms them unchanged. Only the root is expanded, checked and folded when the imported modules are unchanged. A root that declares an `impl` or uses derive is elaborated together with the whole graph, because a generated implementation can conflict with one the root writes; the compile results of the other modules are still reused. `compileProgramSourceOver` is the same with nothing kept.

Resolved Grill Log: elaborate a root that generates code with the whole graph, and reuse the other modules' compile results. _Rationale:_ only whole-graph elaboration sees a generated implementation that conflicts with an `impl` an imported module or the root writes. _Rejected:_ reusing an elaboration computed without the root's generated code, and skipping the conflict check for kept roots.

## Strategy hosts (#1334)

`elaborateGraph` also returns the hosts: the modules given an implementation that another module
asked for. `finish` checks a host under a hosted name, reading and writing that product, keyed by the texts of
the modules that asked for its implementations. A host's contents depend on the program that asked, so
its stored product is keyed by those requesters as well.

Resolved Grill Log: a host is neither looked up in nor written to the cache. _Rationale:_ without
this, a program importing a strategy's module stored it bare, and a later program deriving with
that strategy then lost its implementation, because the bare product was reused. _Rejected:_ keying
the host by the requesting program, which would make every such program a miss for every other.

Superseded 2026-12-25, refs #1349: a host is neither looked up nor written under its bare name. It is
stored under its hosted name and read with its requesters' texts as its sources, so each requester set
has its own product.

## Referenced by

[[src/Pudu/Compiler/_MOC]] · [[Compiler Pipeline]] · [[Template Hygiene]] · [[Pudu CLI]] · [[Repl Session]] · [[Type Interface]] · [[Semantic Interface]] · [[Type Interface Graph]] · [[Compiler Cache]] · [[Lifecycle Settings]] · [[Compiler Program Kept]] · [[Compiler Program Templates]] · [[Compiler Program Kept Spec]]

## Dependency-aware folding (#373)

Compilation accumulates checked products in dependency order. A module with constants receives
only its checked transitive imports through [[Compiler Constants]], in graph order, including their frozen constants and literal
kinds. Cached products contribute the same inputs as freshly checked products. Cycles still admit
signatures; a value depending on an unavailable cyclic initializer remains a diagnostic.

Resolved Grill Log: link checked dependency products for a fold, never untyped frontend trees or
unrelated modules compiled earlier. The evaluator retains capability denial while installing imports.

## Derive index contract (#458)

Analysis products use [[Macro Expansion]] to rebuild documentation from authored modules and settled checked schemes, after graph elaboration. This retains strategy headers and definition comments without exposing generated implementations as authored declarations. Execution products retain no additional documentation or tree traversal.

Resolved Grill Log: [[Doc Index]] is rebuilt only for admitted analysis documentation; ordinary compilation, diagnostics and execution retention remain unchanged.

## Images and hosted products (#1349)

- `ProgramResult` gains `programStored`, the modules whose checked product is stored, by product name and guests. `readSource` is exported for [[Compiler Image]].
- A host is stored under its name from `hostedName`, read and written with its requesters' texts as `Sources`, and recorded in `programStored` with its guests.
- A module whose check reports a diagnostic is not stored, so no product of it is kept for a later start.
