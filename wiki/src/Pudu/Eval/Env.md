---
type: module
path: "@root/src/Pudu/Eval/Env.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.45
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Eval Env]
---

# Eval Env

## Purpose

Own environment frames, control unwinding, and aborts for [[Evaluator]].

## Interface

The exported signatures are the module header's export list; [[Evaluator]] is the only consumer, and every function here is total with respect to the values the earlier phases admit.

### Governance

- The state types live in [[Eval State]]: `Env` holds what a call or a block changes, and `Fixed` holds what a run settles once. This module keeps the operations on them and re-exports the types. Fixed fields are read through their accessors and changed only through `changeFixed`.

- A function literal's capture is **narrowed to what it can reach**. Module scope — every frame that
  was on the stack when the program's declarations finished loading, recorded as `envModuleDepth` —
  is kept whole and by reference, because a name in it may be looked up by a key no syntax spells and
  because it is alive for the length of the program anyway. The frames a call pushed hold only names
  somebody wrote, so the literal is given the ones [[Eval Capture]] says it mentions, collapsed into
  one frame. Each mentioned name is looked up directly in the local frames, innermost first, so the
  work is proportional to the names the literal reaches rather than to every local alive beside it.
  When no module boundary has been drawn yet, the whole stack is snapshotted instead, because nothing
  can be classified as transient. The result is forced rather than left as a thunk: an unforced
  restriction holds the frames it was taken from, which is exactly what it exists to drop, and the
  leak would be invisible because the answer is correct either way.

- The environment records how many frames the stack holds alongside the stack itself. Every push,
  pop, replacement, and whole-stack installation keeps the count exact; `setFrameStack` is the one
  place that measures a rebuilt stack. Local and module lookups then take the boundary offset from
  the recorded count instead of walking the list to measure it, so a lookup does not pay for the
  height of the stack it is already holding.

- The environment carries a frame stack and, separately, the program's implementations. A name is found lexically first and among implementations second. They are separate because their scoping rules are opposite: a function belongs to the module that declared it, and an implementation belongs to the whole program.

- The environment also carries one runtime resource set allocated for the evaluation. Foreign
  handles, callback registrations, desktop, persistent audio, file, socket, thread, channel, mutex, and cell tokens are resolved only inside that set. Captured closures and
  child host threads retain the same set; a different program evaluated in the same host process
  receives a different set.

- Scope frames record the children a structured scope started, in order. The frame is a stack like the environment's, so a nested scope owns only what it began and a task started outside every scope stays cold — which is what makes a detached task unrepresentable.

- An unwind carries what the transfer needs to find its owner. A break and a continue carry their optional label, so a loop can tell one addressed to it from one meant for a loop further out and re-raise the latter untouched; a break also carries the value its loop will produce, which is unit when none was written.
- Lexical and captured frames are restored on both ordinary completion and control unwind. A `return`, `break`, or `continue` may cross any number of blocks without leaking their bindings into the construct that catches it; captured callbacks likewise restore the caller before forwarding an unwind.
- Entering a captured closure replaces its frames, its recorded frame count, and `envModuleDepth`;
  leaving restores all three.
  Swapping only the frames makes a dependency function inherit the root module's boundary, so a
  nested literal can retain an entire imported call stack instead of just the names it reaches.
  Swapping only the frames and boundary leaves the count describing the caller's stack, so a local
  or module lookup measures its offset against a height that is no longer there.
- Data and mechanics only: nothing here decides program meaning that [[architecture/SEMANTICS]] assigns to another phase.
- Failures are reported as `E7xxx` diagnostics through [[Eval Env]], never as host exceptions or partial values.
- Every operation is defined for the value shapes the evaluator can produce, and says so explicitly for the shapes it cannot.

- **Which sum a variant belongs to is recorded as declarations are installed.** A runtime value names the variant it is and nothing else, so without this an implementation written for `List` is unreachable from a `Cons`.

### Linkage

- **Requires:** [[Eval Value]], [[Syntax Tree]], [[Diagnostic Model]].
- **Consumed by:** [[Evaluator]].

## Algorithm

`withNewFrame` creates a private [[Eval Frame]] CellFrame for lexical block
bindings, while module/parameter frames keep their existing representation.
Assignment distinguishes an immutable rebuilt frame stack from an in-place
cell/slot write; the latter returns the existing Env and frame stack.
Resolved Grill Log: preserve missing-name search and all scope cleanup paths;
do not copy unchanged state after a private storage write. A narrowed capture
reads only reachable names from the local frames; an unmarked stack is still
snapshotted through frameSnapshot before retaining local bindings.

Environment combinators run the nested evaluator directly and normalize both `Done` and `Unwound` outcomes before returning them. Frame cleanup is therefore part of the combinator rather than a monadic continuation that an unwind can skip; there is no caching, mutation, or reflection.

## Negative Logic (Prohibited Paths)

- No typing, coercion, or dispatch. Resource accessors expose identity but resource operations and
  teardown remain in their owning runtime modules.

## Edge Cases

- A shape this module cannot handle produces a diagnostic naming the shape, never a default value.
- The call depth limit is 4096, which is high enough for real recursive programs while still preventing stack overflow on infinite recursion. `descend` builds its refusal from [[Diagnostic Evaluation]], so the native runtime — which bakes the same text into every call site — and the interpreter print identical `E7002` output.
- Aborts carry no recoverable environment; ordinary results and unwinds retain changes outside the lexical frame being removed.

## Depth

DEPTH 0.45 (MEDIUM). It keeps one concern out of [[Evaluator]], which would otherwise exceed the size the delivery rules allow.

## Grill Log

- **Q:** Why a separate module rather than more of [[Evaluator]]? **A:** Because the walker would pass 500 lines and stop being reviewable. _Rationale:_ the split follows a real seam — values, environment, matching, and operators are independently testable. _Rejected:_ one large evaluator file.
- **Q:** Why not express frame restoration as `push; action; pop` in the evaluator monad? **A:** An unwind deliberately short-circuits monadic continuation, so the `pop` would never run and a block-local binding could change later dispatch. _Rationale:_ `withFrame` and `withCaptured` inspect the nested outcome and restore frames for both completion paths. _Rejected:_ cleanup in an ordinary bind continuation.
- **Q:** Can a captured environment borrow `envModuleDepth` from its caller? **A:** No. The caller's
  depth classifies a different frame stack. _Rationale:_ `Captured` transports the boundary with the
  frames and `withCaptured` restores the caller's pair on both completion paths. _Rejected:_ frame-
  only capture switching.
- **Q:** Snapshot every local frame before restricting a capture? **A:** No. Search only the names
  the literal reaches, innermost frame first, and keep the first value found. _Rationale:_ a lookup
  on the frame stack answers exactly what a snapshot of the whole stack followed by a restriction
  would have kept, while a literal that mentions a few names no longer copies every local alive
  beside it. Module scope stays whole because an unspelled key may still be needed. _Rejected:_
  snapshotting the locals and filtering afterwards, which made capture cost grow with the number of
  locals rather than the number of reached names.
- **Q:** Measure the frame stack with `length` at every local or module lookup? **A:** No. Record the
  height on the environment and update it at every stack mutation. _Rationale:_ the boundary lookup
  only needs a count, and a deep call stack otherwise pays a list walk per lookup in addition to the
  search it was already doing. _Rejected:_ caching a computed count outside the environment, where a
  capture swap could leave it stale.
- **Q:** Keep process-global resource tables? **A:** No. _Rationale:_ one evaluation's teardown could
  close another concurrently evaluated program's live resources. _Rejected:_ serializing all
  embedded evaluations behind one global lock.
- **Q:** Store foreign ownership outside the environment? **A:** No. _Rationale:_ captured closures
  and child threads need the same claims, while independent evaluations need disjoint teardown.
  _Rejected:_ a global foreign-address registry.
- **Q:** Reuse an integer desktop token across evaluations? **A:** No. _Rationale:_ each environment
  owns a distinct [[Eval Desktop]] registry, so teardown and stale-token checks cannot affect another
  program. _Rejected:_ a process-global window table.
- **Q:** Share audio-stream tokens between evaluations? **A:** No. _Rationale:_ their native queues
  and callback lifetime belong to one runtime scope just like windows and handles.
- **Q:** Why introduce `updateExisting` alongside `update`?
  **A:** Updating a mutable binding previously required searching the frame hierarchy with `lookupName` to check existence and then searching again to write the new value; `updateExisting` performs the traversal and mutation in a single pass, returning a boolean indicating whether the binding was present.

- **Q:** Update a binding by testing membership and then inserting? **A:** No. _Rationale:_ that
  walked each frame's map twice per assignment (#423); `alterF` replaces the value in the walk that
  finds it. `lookupLocal` answers from the frames calls and blocks pushed, using `envFrameCount` in
  O(1) instead of `length (envFrames env)`, so a dotted read can tell a local from a module member
  without traversing the entire call stack.
- **Q:** Snapshot every local frame before restricting keys in `capturedFrames`? **A:** No.
  _Rationale:_ looking up only the keys in `reachable` directly across local frames produces the exact
  same captured map while avoiding O(V) snapshots of unreachable sibling locals. _Rejected:_ full
  `mapM frameSnapshot locals` followed by `Map.restrictKeys`.
- **Q:** Where does a run keep compiled bodies? **A:** In `envCompiledBodies`, set only by a
  program's run; `Nothing` everywhere else, so compile-time evaluation stays on the tree walker.
  `lookupModule` answers from module scope alone, which is what lets [[Eval Compile]] resolve a
  module's function once; `runtimeIO` runs the runtime's own bookkeeping, never refused for lack of
  effects.
- **Q:** Keep frames as name maps only? **A:** No. _Rationale:_ a frame is now a [[Eval Frame]],
  either a map or a compiled body's slot frame. `enterSlots` turns a call's parameter frame into its
  body's slot frame and points `envSlots` at the array for the call, restoring the caller's on every
  exit; `readSlot` and `writeSlot` are that body's code reading and writing by position.
## Resolved Grill Log for #876

[[Eval Runtime]] allocates the [[Foreign Callback Store]]. Evaluation
environments reached through calls or workers retain the same per-run store.

## Resolved Grill Log for #876 — Interpreter callback values

The registration store is shared by the run. Invocation ancestry belongs
to the active callback frame and follows that frame when it calls unregister.
A new worker begins with an empty ancestry. The run's native context cache
belongs to the same lifetime as the logical callback store.

## Passing calls (#1336)

`passing :: Text -> Maybe Span -> Evaluator a -> Evaluator a` runs an action and, only when the action aborts, adds the named call to the diagnostic through `withCall`. A call that succeeds records nothing, so a run without failure pays no cost beyond the wrapper. [[Eval Call]] wraps the body of every closure call in `passing`, so a failure lists each closure it passed through, innermost first. The trace is described in [[Diagnostic Model]] and printed by [[Diagnostic Calls]].

`within :: [Call] -> Evaluator a -> Evaluator a` adds several calls at once, innermost first, to an aborting action. It serves bodies lowered into the code that calls them, which were never separate calls at run time, so their calls are recorded together when the action stops.

Resolved 2026-12-24, refs #1336: the trace is built while unwinding because the success path must stay unchanged. See [[Diagnostic Calls]] for the bounds and the reasons values are left out.

## Place of a failure (#1336)

`envPlace :: !(Diagnostic -> Text)` says where a failure happened, as text a program can report. A run starts with a function that answers the empty text, so a run given no sources says nothing about its position. [[Eval Program]] installs the real function through `evaluateProgramEntryPlaced`, built from [[Diagnostic Calls]] `renderPlace` over the program's sources. [[Eval Call]] reads it when a contained action aborts, so the position travels with the message. The runner produces the text rather than the evaluator because positions need the sources, and only the runner holds them.

## Register VM flag

`envVm` is set by `runCounted` in [[Evaluator]] from the `PUDU_VM` variable. Setting `PUDU_VM=off` makes it
False, so every register VM is skipped and every loop stays on the evaluator.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Evaluator]] · [[Diagnostic Evaluation]]

## MultiMap execution allocation

Inline the small Evaluator Functor/Applicative/Monad combinators so nested pure
primitive calls can fuse their Done/environment continuations at -O2. The three
result paths remain identical. The MultiMap loop-only control measured 1.29s tree
and 0.29s compiled before this cut.

Resolved Grill Log: expose existing combinators to optimization; introduce no
mode override, new state, control-flow policy, or effect behavior.

The measured Loop allocation profile also exposes name lookup and assignment
as hot cross-module boundaries. `lookupName` and `updateExisting` permit inlining
so their existing result/environment continuation can fuse with consumers.
Resolved Grill Log: keep the same frame search, optional tally, method fallback,
and failure paths; accept only ordinary optimized benchmark improvements.

## Shared compile-time boundaries

[[Compile Time Limits]] supplies the existing depth/iteration constants to both
evaluation and derive residualization. Runtime loop policy and thresholds remain
unchanged. Resolved Grill Log: one phase-neutral declaration prevents nested
compiler expansion and ordinary constant evaluation from drifting apart.

## Record field order (#519)

`envRecordFields` maps a record type, or a record-payload variant, to its
declared field names. `inDeclaredOrder` rearranges written fields into that
order and leaves them alone unless they are exactly the declared set, since a
name shared across modules may then belong to another type.
## Bound provider evidence (#743)

lookupMethod normalizes compiler-resolved Owner.::canonical.trait::member keys into the exact canonical.trait.Owner.member implementation key. Ordinary names retain their previous lookup. Missing selected providers never fall back to the shared receiver method slot. This is symbol lookup, not runtime trait inference.

Resolved Grill Log: preserve the checker-selected provider through ordinary executable symbols,
including retained methods and receiver aliases. Do not infer a provider from declaration order,
receiver spelling, or runtime type arguments. Existing evaluation order and lending stay intact.
See [[Bound Provider Delivery]].

## Declared order over canonical construction (#798)

`declaredOrder` and `inDeclaredRecord` put a constructed record's fields in
declaration order, found by the record's owner or, for a construction
spelled through an alias, the owner's own name. Construction itself is
dev's `recordConstructor`; only the stored order changes (#519).

## Drop scopes (#1028)

A `Held` entry is either a name or a value. `installDrops` enables drop scopes; `scopedFrame` keeps frame cells while drops are active, records owned binders in the innermost scope, and drops them newest first on `Done`, `Unwound` and `Aborted`. `registerOwned` keeps a shadowed name's old value by value; `dropNow` releases a replaced or discarded value; `releaseTemporary` drops a marked statement value; `ownedName` answers whether the nearest binding owns its value.

Resolved Grill Log: a scope owns bindings, not spellings; a stop during cleanup still runs the remaining drops, and a second stop ends cleanup with that stop reported.
## Temporary owners (#1028)

An operand scope can hold values before they have a binding. `registerOwnedValue` records a marked value in that scope; `transferTemporaryDrops` hands its values to a newly built aggregate or callee; `withTemporaryDrops` drops anything still held on normal exit, control unwind, or abort. Cleanup retains the established newest-first order and continues after a drop stops.

Resolved Grill Log: nested operand scopes isolate their owners. A successful child construction transfers into its parent scope; a later sibling failure therefore drops each value once, in reverse evaluation order.

## Run identity for loop caches (#1212)

The environment field `envVmRun :: Maybe Unique` names the program run that owns the cached loop plans
([[Eval Loop Plan Cache]]). [[Evaluator]] sets it once per run in `runCounted`. A `Nothing` value keeps
nothing: the caches are read and written only when a run identity is present. Resolved 2026-12-15, refs
#1212: a `Unique` is used instead of a counter so that two runs in one process never share an identity.

## Direct entry (#1369)

[[Eval Call Enter]] changes the environment once when it enters a closure and once when it leaves. Entry replaces the frames, the frame count, the module depth, and the slots together, and leaving restores all of them, on completion and on control unwind. `entersDirectly` answers whether the run allows direct entry: no drops installed, no work being counted, and the call depth within the limit.

`lookupMemberOf` answers the implementation a type provides for one member. A plain member name is found in the member index of `Fixed`; a member written with its trait, which contains a colon or a dot, is looked up by its whole key.

Resolved 2026-12-25, refs #1369: a call past the depth limit is not entered directly, so the general path reports the diagnostic.
