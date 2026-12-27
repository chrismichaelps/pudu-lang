---
type: module
path: "@root/src/Pudu/Compiler.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.32
depth_status: SHALLOW
coupling: 2.0
interface_stability: 1.0
tags: [module, shallow]
aliases: [Compiler Pipeline]
---

# Compiler Pipeline

> `{-| @Program.Compiler.Module — orchestrates explicit compiler phases -}`

## Purpose

Provide the public phase orchestration entry point. In the first slice it lexes and parses [[Source Text]], combines ordered [[Diagnostic]] values, and withholds syntax when blocking errors exist. It will deepen as semantic/runtime/backend products are added.

The executable module is rewritten with both integer kinds and static selections.

## Interface

### Signatures

```haskell
data FrontendResult = FrontendResult
  { frontendTokens :: ![Token]
  , frontendModule :: !(Maybe Module)
  , frontendDiagnostics :: ![Diagnostic]
  , frontendAuthoredGenerics :: ![Located Declaration]
  , frontendShapeFunctions :: !(Map Text Function)
  }
  deriving stock (Eq, Show)

runFrontend :: Source -> FrontendResult

data CompileResult = CompileResult
  { compileTokens :: ![Token]
  , compileModule :: !(Maybe Module)
  , compileSyntax :: !(Maybe Module)   -- tooling tree; never linked or evaluated
  , compileMethods :: ![(NominalId, Text, Scheme, Span)]  -- this module's declared methods, by owner, with name spans
  , compileResolution :: !(Maybe Resolution)
  , compileTypes :: !(Maybe TypeInfo)
  , compileDiagnostics :: ![Diagnostic]
  }
  deriving stock (Eq, Show)

runCompile :: Source -> IO CompileResult

data CompileContext = CompileContext
  { contextExports :: !ExportIndex
  , contextTypes :: !InterfaceGraph   -- prepared once per program; see [[Type Interface Graph]]
  , contextStrictImports :: !Bool
  }
emptyCompileContext :: CompileContext
compileFrontendWith :: CompileContext -> FrontendResult -> IO CompileResult
compileFrontendWithDependencies
  :: Map Text (Map Text Frozen) -> Map Span Text -> [(Text, Module)]
  -> CompileContext -> FrontendResult -> IO CompileResult
runCompileWith :: CompileContext -> Source -> IO CompileResult
```

`frontendAuthoredGenerics` holds the declarations each use of which becomes a copy, as written: templates, and functions and types whose parameter is bounded by a shape (`copiedAtUse`, [[Expand Template]]). Expansion removes them. `documentedModule :: FrontendResult -> Module -> Module` puts them back and drops every declaration with a generated name, which is the module [[Doc Index]] describes.

`frontendShapeFunctions` holds the exported functions whose type parameter is bounded by a shape, as written. Importers make their own copies of them ([[Compiler Program Templates]]), so a module that declares anything copied at its use is not read from the syntax store, and a change in a body reaches every module that copied it.

`FrontendResult` also carries `frontendRefinements`, every refinement type the module declares, read from the parsed module before expansion like `frontendTemplates`, so importers can reject direct construction of those types (`E1075`) per [[Expand Template]]. Visibility is applied by [[Compiler Program]], not here.

### Governance

- `compileFolded` holds the constants folding computed that are plain data; linking binds them
  instead of evaluating their initializers again ([[Eval Frozen]]).

- Compiling runs the evaluator to fold constants, and the evaluator lives in `IO` so that a program
  can reach the world. Folding itself never does: it runs with effects denied. The `IO` in
  `runCompile`'s type is a type, not a permission.

- A successful type check also produces a [[Doc Index]]. Documentation is a compiler product, not a
  separate pass over the same files: building it anywhere else would mean re-deriving types that
  the checker already computed, and letting the two disagree.
- The index is produced even when the module has errors, because a reader consults documentation
  most when the code is not working.

- A module-scope `const` is evaluated at compile time, after typing and only when typing succeeded. [[architecture/SEMANTICS]] makes such a constant a compile-time value, so its initializer's failure is a compile diagnostic produced by the same bounded evaluator that runs the program.

- Phase order is fixed: lex, parse, expand macros, resolve names, check types, then evaluate module constants.
- Each phase runs only on what the previous one admitted — resolution on a parsed module, typing on a resolved one — so a syntax error never earns a second explanation from a later phase, matching the earliest-phase rule in [[architecture/SEMANTICS]].
- Parser still runs after lexical errors when a token stream exists, allowing useful independent diagnostics.
- The module result becomes `Nothing` when any error-severity diagnostic exists; raw parser result is not exposed as compilable.
- `recoveredSyntax` returns the lexer's tokens and the parser's recovered tree for text that does
  not parse. It is a tooling product only: it is never resolved, checked, linked, or evaluated, and
  a recovery node in it is a hole.
- `compileSyntax` is the tree tooling reads positions against: the expanded parsed module whenever
  the frontend admitted one, kept even when resolution, typing, or folding reported errors. An editor
  adding a match arm is looking at a non-exhaustive match, and the tree is exactly what it needs.
  `compileModule` alone is the executable product; nothing links or evaluates `compileSyntax`.
  It is the parsed tree after [[Compiler Literals]] resolves its integer literals.
- `compileSchemes` keeps inference's settled schemes lazily, so tooling can index the authored
  tree — with the derive declarations elaboration removed — against the same signatures.
- `compileMethods` is only the module's own methods, which keeps it proportional to the module; a
  product reused from the cache carries none, so tooling compiles without the cache.
- Diagnostics are combined and sorted once at the boundary.
- `runCompile` remains the isolated-source convenience API and delegates through `emptyCompileContext`, whose opaque-import mode preserves isolated tools and interactive buffers without a loaded program. [[Compiler Program]] parses each source once and calls `compileFrontendWith` with authoritative semantic and type interfaces.
- A compile context contains pure interfaces only. Filesystem discovery and IO errors never enter this module.

### Linkage

- **Requires:** [[Source]], [[Lexer]], [[Parser]], [[Name Resolution]], [[Semantic Interface]], [[Type Boundary]], [[Type Interface]], [[Token]], [[Syntax]], [[Diagnostic Model]].
- **Consumed by:** [[Compiler Program]], CLI, tests, and later compilation/evaluation entry points.

## Algorithm

1. `runFrontend` lexes/parses once and gates its module.
2. `compileFrontendWith` resolves against the semantic export index when the context is authoritative, or retains the isolated opaque-import behavior otherwise.
3. If resolution admits the module, form its imported type context and check types.
4. Stable-sort diagnostics, preserve phase products, and hide an invalid compilable module.

## Negative Logic (Prohibited Paths)

- No phase implementation logic in orchestration.
- No short-circuit after lexical diagnostics unless the lexer cannot produce its guaranteed stream.
- No printing, filesystem access, exit codes, or exception handling.
- No marking warnings as errors here.
- No dependency traversal, source-root inference, or interface construction; [[Compiler Program]] owns those policies.

## Edge Cases

- Empty source yields tokens plus diagnostics and no module.
- A recovered parser module remains hidden when diagnostics include errors.
- Warnings alone retain the module.

## Depth

DEPTH 0.32 (SHALLOW by current scope). This is intentional temporary orchestration, not a speculative abstraction. Its interface becomes valuable as it hides semantic configuration, caches, targets, and products in later slices. Deletion now would only move a few calls.

## Grill Log

- **Q:** Does the rewrite of `[]` change what tools read? **A:** No; only the evaluated module carries it. `compileSyntax` keeps `value[i, j]` as written (#534).

- **Q:** Should a shallow orchestrator exist? **A:** Yes as the stable public composition point, but do not add service abstractions around it. _Rationale:_ later phases need one boundary and tools must not orchestrate independently. _Rejected:_ every caller directly chaining phases; framework-style pipeline objects.
- **Q:** Parse after lexical errors? **A:** Yes, because invalid tokens preserve progress. _Rationale:_ multiple actionable diagnostics improve tooling. _Rejected:_ fail-fast on first phase.
- **Q:** Return recovered AST with errors? **A:** Keep it internal; public compilable module is `Nothing`, while future tooling API may expose an explicitly recovered tree. _Rationale:_ prevent accidental compilation of poison nodes. _Rejected:_ treating recovery AST as valid.
- **Q:** Why keep a tree for tooling after a later phase fails? **A:** Completion, hover, and
  navigation ask which construct a position is in, which parsing alone answers. _Rationale:_ a type
  error must not cost the editor its syntax. _Rejected:_ relaxing `compileModule` admission, which
  would let a rejected module reach linking.
- **Q:** Should program compilation re-run the frontend after graph discovery? **A:** No; pass the saved `FrontendResult` into `compileFrontendWith`. _Rationale:_ a module is parsed once per program compile and phase provenance stays stable. _Rejected:_ calling `runCompile` again for every loaded source.
- **Q:** Apply authored selections to the tooling syntax too? **A:** No; tooling reads what was written. Generated owner annotations lower to printable ordinary selections.

## Variants

- Split tooling analysis and build pipelines once type checking exists, sharing explicit phase products rather than boolean flags.

## Shapes for lowering (#563)

`CompileResult` carries `compileShapes`, the checked module's import-aware
record and sum shapes, or nothing when checking did not run.

## Lifecycle settings (#1084)

`contextLifecycle :: LifecycleSettings` holds the unstable features the program's package accepts and the release its `package.language` targets, as read by [[Lifecycle Settings]]. [[Compiler Program]] reads them once per program and passes them in; `compileFrontendWith` copies them into each module's `ImportTypes`. A context built with `emptyCompileContext` has `noSettings`: no feature accepted and no availability check.

## Referenced by

`rejectFrontend` retains parsed syntax/tokens and phase diagnostics while
withholding executable/resolution/type/fold products after graph elaboration
fails. [[Compiler Program]] uses it for the whole failed graph so a template
author error cannot become one missing-method error per caller. Resolved Grill
Log: preserve authored tooling syntax and report only the earliest failed phase;
never cache rejected generated evidence or run constants after phase refusal.

[[src/Pudu/_MOC]] · [[architecture/LANGUAGE]] · [[architecture/OVERVIEW]] · [[Tooling]]

## Places

Typing receives the resolution's `var` use spans, so the checker's assignment rules and the resolver's scopes cannot disagree. See [[ADR-0022-lending-a-place]].

## Imported constant environments (#373)

`compileFrontendWithDependencies` accepts checked dependencies in link order, their frozen
constants and integer kinds. The isolated API supplies an empty dependency list. Folding uses
these executable products only after the consumer passes resolution and typing.

Resolved Grill Log: imports have the same scope during folding and execution. Reuse the evaluator's
linker with effects denied rather than inventing constructor or alias lookup in the compiler.

## Static field owner selection (#457)

After checking, lower generated complete static owners through [[Compiler Literals]] for the
tooling syntax too. Preserve every authored node and unresolved literal; only the new generated
owner annotation becomes an ordinary explicit method application. Resolved Grill Log: retain
position fidelity and existing public grammar while making generic expansion executable.

The same settled owner syntax feeds constant folding after successful checking. Failed checking
retains its original tooling tree and never folds. Resolved Grill Log: a generated static call
must use the same selection during constant evaluation and ordinary execution.

Folding uses the fully settled executable syntax, including selections inside generic method
bodies, and the same tree supplies the executable product. Resolved Grill Log: resolving only
the derived call's owner leaves a nested parameter call erased during constant evaluation; reuse
the existing complete literal/selection projection once rather than adding a folding resolver.

## Bound provider evidence (#743)

Pass moduleProviders into the existing executable projection before folding or publication. Authored compileSyntax retains source member names and implementation trait paths.

Resolved Grill Log: preserve the checker-selected provider through ordinary executable symbols,
including retained methods and receiver aliases. Do not infer a provider from declaration order,
receiver spelling, or runtime type arguments. Existing evaluation order and lending stay intact.
See [[Bound Provider Delivery]].

## Canonical record owners (#761)

Pass moduleOwners separately into executable projection before folding and caching. Authored tooling syntax remains unchanged.

Resolved Grill Log: separate semantic roles even at identical generated spans. No runtime span lookup, provider overwrite or shortened owner. See [[Canonical Runtime Owner Delivery]].

## Native widening evidence (#956)

Resolved Grill Log: the full compilation product carries the module's
successful dynamic widenings. Frontend-only and unchecked results carry
an empty collection. The source of evidence is checking.

## Ownership facts through compilation (#1028)

`compileFrontendWithDependencies` passes `moduleMoves` to `resolveLiterals` beside the literal kinds, selections, providers and owners, so the settled module carries each moving use as `::move`. The owned-binder spans ride in `moduleIntegerKinds` under `::owned`; no new compile-product field is added. Cached and fresh products therefore carry the same ownership facts.

Resolved Grill Log: moves belong to the settled syntax both engines read, not to a parallel cache field that could drift. A module's own `Drop` trait is not the prelude's.

## Prompt rebinding (#1260)

The compile context names the prompt's one function, whose statements may bind a name an earlier statement bound. Every other function and block keeps the rule that a name is bound once. A saved module opens a nested block where a name is bound again.

Resolved Grill Log: the context carries the rule as data, so the program compiler does not decide it from the source text. _Rationale:_ the compile that checks a prompt entry and the compile that checks a saved file must agree on the same rule. _Rejected:_ a separate prompt compiler.
