---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Program.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.45
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.85
tags: [module, medium, runtime]
aliases: [Eval Program]
---

# Eval Program

## Purpose

Run a program, fold a module's constants, and link what either depends on.

## Interface

```haskell
evaluateEntryPoint     :: Map Span Text -> Text -> Module -> IO EvalOutcome
evaluateProgramEntry   :: Map Span Text -> [(Text, Module)] -> Text -> Module -> IO EvalOutcome
evaluateProgramEntryPlaced
  :: (Diagnostic -> Text) -> Map Text (Map Text Frozen) -> Map Span Text -> [(Text, Module)]
  -> Text -> Module -> IO EvalOutcome
evaluateProgramTallied :: Map Span Text -> [(Text, Module)] -> Text -> Module -> IO (EvalOutcome, Map Text Int)
evaluateModule         :: Map Span Text -> Module -> IO EvalOutcome
foldModule :: Map Span Text -> Module -> IO (EvalOutcome, Map Text Frozen)
foldModuleWith
  :: Map Text (Map Text Frozen) -> Map Span Text -> [(Text, Module)]
  -> Module -> IO (EvalOutcome, Map Text Frozen)
evaluateInteractiveBlock :: Bool -> Map Span Text -> [(Text, Module)] -> Module -> Located Block -> Evaluator Value
```

### Governance

- **Folding answers with its values.** `foldModule` evaluates a module's constants with effects
  denied and answers with its diagnostics and every constant that froze ([[Eval Frozen]]).
  `evaluateProgramEntryFolded` and `evaluateProgramTalliedFolded` link with those values, by module
  path, bound in place of evaluating the initializers again.
- **A placed entry names failures.** `evaluateProgramEntryPlaced` takes the function that says where a
  failure happened and sets it in the environment before linking, so a contained action can answer its
  place with its message. `evaluateProgramEntryFolded` is the same with a function that answers nothing.
- **One entry action, two runners.** Linking, scoping the root, and calling (and awaiting) the entry
  point are one action. An ordinary run executes it with no counters, so no tally site does more
  than a comparison; only the tallied entry allocates counters and reads them back.

- **This depends on the evaluator rather than the other way round**, so nothing
  here needs a capability record. The recursion the rest of the evaluator
  carries does not reach out this far: a program is run once, and running it
  never asks to run another.
- Each dependency is loaded in a frame of its own and republished under its
  dotted path, and **a module's functions capture the module they were declared
  in**. Without that every module shared one namespace, so the last one linked
  shadowed every earlier one for everybody.
- The root gets a frame of its own, so its declarations shadow a dependency's
  rather than sharing the last one linked.
- **One published frame is the registry of what has been linked.** Every linked
  module's declarations are in it under their canonical paths. A module is
  linked in an environment of its own — its declarations, its import aliases,
  the builtins, and the published frame as it stood — so a lookup inside it
  walks five frames however many modules the program has. Leaving every
  module's frames on the stack made a lookup that missed, which every field
  access does once, walk three frames per module linked before it; an import
  read every frame for its path where it now reads one ordered range.
- **A rebuilt frame stack installs its height with its frames.** Linking replaces
  whole stacks rather than pushing one frame at a time, so it records the new
  length in the same step. A later local or module lookup then uses that count
  instead of measuring the stack the linker just installed.
- What inference settled on for each integer literal is a required argument, not
  a default. A caller that forgot it would get a program whose declared widths
  are not enforced, and nothing would say so.
- Compile-time folding runs the same interpreter with effects refused, which is
  why a `const` that reads a file is stopped at the boundary rather than
  quietly reading it while the compiler runs.
- Resource lifetime is owned by the evaluator runner, not this linkage surface.
  Every outcome, unwind, abort, or host exception tears down that run's isolated
  resource set without touching another concurrent evaluation.

### Linkage

- **Requires:** [[Evaluator]], [[Eval Env]], [[Eval Install]], [[Eval Value]].
- **Consumed by:** [[Compiler Pipeline]], [[Repl Session]], [[Repl Evaluation]], [[Tooling]].

## Algorithm

Link the dependencies, push a frame for the root, install its declarations, look
the entry name up, and call it.

## Negative Logic (Prohibited Paths)

- No expression evaluation of its own — that is [[Evaluator]], which this
  imports.
- No compiling. A module arrives parsed and checked; running something that did
  not compile is what the pipeline refuses before reaching here.
- No process-global close operation. Linkage cannot know which resources belong
  to another evaluator running in the same host.

## Grill Log

- **Q:** Why does this not take a capability like the checker's splits do?
  **A:** Because there is no cycle to express. _Rationale:_ every other split in
  this codebase separated two halves of a real recursion, and this one separates
  a surface from the thing it sits on — the dependency runs one way only, so an
  ordinary import states it exactly. _Rejected:_ a record for symmetry with the
  other splits, which would claim a cycle that does not exist.

## Import qualifiers

`import M` binds every name of `M` under `M`'s last segment, `import M as N` under `N`, and
`import M { a, b }` binds those names alone and no qualifier. The segment comes from
[[Syntax Name]], which the checker asks too, so a qualified name the checker admits is one this can
find.

### Resolved Grill

- **Q:** Bind a qualifier only where `as` was written? **A:** No. The checker resolved names against
  the last segment regardless, so the unaliased form type-checked and then aborted with an undefined
  name. Both sides settle a qualifier through one function.

- **Q:** Do linking frames need slots? **A:** No. _Rationale:_ linking runs before any compiled body,
  so every frame it reads and replaces is a name map, wrapped and unwrapped at its boundary.
Resolved Grill Log (#1277): an entry that stops at `?` on a failure reports the failure it met; other early exits keep their message. _Rationale:_ the reader needs the value that ended the entry, while other exits have no function to leave. _Rejected:_ one message for every early exit.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Evaluator]] · [[Compiler Pipeline]]

## Interactive linkage

`evaluateInteractiveBlock` rebuilds module frames around a retained local frame,
resets method/variant registries, merges checked integer-kind maps to preserve
captured closure spans, links dependencies and runs only the supplied new block.
It marks the rebuilt declarations as module scope before pushing retained locals,
so literals created by later REPL entries narrow those locals instead of treating
the whole retained session as durable module state.
Resolved Grill Log: declaration evaluation remains separate from local statement
execution; callers must check compatibility before retaining values across source
changes. Module constants may be folded again; prior local effects never replay.

Resolved Grill Log: Mark module scope before restoring retained locals. Reversing
that order classifies every previous REPL binding as module state and defeats
selective capture for long-running sessions.

## Folding imports (#373)

`foldModuleWith` links checked dependencies using their frozen constants, installs the current
module's import aliases and loads its declarations in a separate frame. Integer-kind maps include
the dependencies. `foldModule` remains the isolated-source wrapper. The entire action runs with
effects denied, including imported calls and dependency linking.

Resolved Grill Log: the runtime linker already owns module scopes and all three import forms;
folding reuses it. Constructor arrays, selected constants and calls retain canonical module identity.

Resolved Grill Log: builtins reside in their own frame before aliases are installed. Loading the
root's declarations must not reinstall them over selected imports with names such as `show` or
`Some`; folding uses `loadModuleDeclarations`, matching runtime root loading.

## Entry call span (#524)

The entry is called with its own name's span. Before, it was called with no
span, so an entry that takes parameters had its arity refusal fall through
`fallbackDiagnostic Nothing` and the process died on `error`; under
`pudu test` that ended the whole run. Now it is E7003 at the entry's name.

## Record field order (#519)

Reloading declarations for an interactive block clears the record field-order
table with the variant owners.
## Canonical record owners (#761)

Root, dependency, folding and interactive module installation supply the defining module path to the named loader. Folded records keep the same owner as runtime records.

Resolved Grill Log: identity comes from the checked declaration, never import order or a basename guess. Preserve observable labels, lexical shadowing, field effects and failure provenance; no runtime filesystem lookup. See [[Canonical Runtime Owner Delivery]].

## Entry call site (#871)

The entry is called with no arguments at the entry function's name. A
parameter without a default then stops with the ordinary E7003 missing
argument diagnostic located there; defaults are evaluated as at any call.

Resolved Grill Log: **Q:** Refuse entry parameters in checking? **A:** No;
checking accepts them and tooling analyses such modules, so the run reports
the call it makes. _Rejected:_ an unlocated abort, which had no diagnostic to
render and ended the process with an internal error.

## Drop installation (#1028)

Module installation installs the drop runner when any `Drop` implementation is present, so a program without `Drop` pays nothing for drop scopes. The entry and every installed body share the same `Drop.<owner>.drop` lookup.

Resolved Grill Log: drop support is a property of the program, not of a call site; a cached module and a fresh one install the same runner.
