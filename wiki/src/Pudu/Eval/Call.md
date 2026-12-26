---
type: module
path: "@root/src/Pudu/Eval/Call.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.65
depth_status: DEEP
coupling: 5.0
interface_stability: 0.75
tags: [module, deep, runtime]
aliases: [Eval Call]
---

# Eval Call

## Purpose

Call something, reach a name through a path, and join the tasks a scope owns.

A type-applied callee binds the types it carries, as witnesses, to the callee's type parameters; a method called on a receiver keeps them through `prepareMember`. Witnesses enter the callee's frame before its parameters.

## Interface

```haskell
data CallNeeds = CallNeeds
  { callEvaluate :: Located Expression -> Evaluator Value
  , callBlock    :: Located Block -> Evaluator Value
  , callCompile  :: Closure -> FunctionBody -> Evaluator Prepared
  }

evaluateCall   :: CallNeeds -> Span -> Located Expression -> [Located Expression] -> Evaluator Value
callClosure    :: CallNeeds -> Closure -> [Value] -> Maybe Span -> Evaluator Value
prepareMember  :: (Closure -> Closure) -> CallNeeds -> Span -> Span -> Value -> Text
               -> Evaluator (Lent -> [Value] -> Evaluator Value)
dispatchCall   :: CallNeeds -> Span -> Lent -> Value -> [Value] -> Evaluator Value
directEntry    :: CallNeeds -> Closure -> Int -> Evaluator (Maybe Entry)
awaitTask      :: CallNeeds -> Span -> Value -> Evaluator Value
evaluateScope  :: CallNeeds -> Span -> Located Block -> Evaluator Value
readPath       :: CallNeeds -> ...
```

### Governance

- A call's arguments are expressions and an expression may be a call, so **what
  this needs of the evaluator arrives as a record**: an argument is an
  expression, a function's body is a block.
- **A local path head takes precedence; other paths read longest-binding-first.** `a.b.c` may be a module member, a
  field of a field, or a method on a value, and the longest name that actually
  binds is the one the reader meant — trying shortest-first would find a
  variable `a` and then fail on `.b` for a module that was in scope all along.
- **A method is found under the variant's own name and then under the type that
  declares it.** A value names the variant it is, and an implementation is
  written for the sum; without the second lookup no trait method worked on any
  sum type at all.
- A scope joins the children it started, in the order they started, before it
  yields. Deterministic order is what makes failure selection predictable rather
  than a race.
- Type arguments written at a call are not erased before it. Types have no
  run-time form, but the syntax the reader wrote is still here and names which
  instantiation was meant.
- Built-in string methods on `StrValue` receivers are fast-dispatched directly in
  `evaluateCall` via `callStringMethodFast`, bypassing `receiverOwners` queries and
  avoiding intermediate `StringMethodValue` heap closure allocations.
- `scopeTo` is defined in [[src/Pudu/Eval/Call/Scope]] and re-exported here. It attaches the declaring
  module's frames to every unattached function a linked declaration holds, including functions nested in
  constants, and classifies those frames as module scope. Calls then carry that exact boundary into nested
  literals instead of inheriting the calling module's depth.

### Linkage

- **Requires:** [[Eval Env]], [[Eval Value]], [[Eval Builtin]], [[Eval Operator]],
  [[Eval Dispatch]], [[Eval Call Path]].
- **Consumed by:** [[Evaluator]], which ties the record, and through it
  [[Eval Program]] and [[Eval Loop]].

## Algorithm

Resolve the callee, evaluate the arguments left to right, then dispatch on what
the callee turned out to be — a closure, a builtin, a method value, or a
constructor.

## Negative Logic (Prohibited Paths)

- No importing [[Evaluator]] — the record is the path back.
- No typing. What a call means was decided by [[Type Check Call]]; deciding it
  again here would put one rule in two phases.

## Grill Log

- **Q:** Why not search the program's methods at run time? **A:** Because the answer would depend on modules the reader never imported and could differ from the checked type. _Rationale:_ checking records which trait answers and the engines read that name, so each engine computes what was checked. _Rejected:_ a run-time lookup of every method the program declares under a built-in name.
- **Q:** How do `#index` and `#setIndex` run? **A:** `callIndexMember` finds the receiver's own `index` or `setIndex` by its method owners and calls it as a qualified call is, receiver first; `#setIndex` receives the receiver lent, so `setIndex`'s change is written back to the place (#534).

- **Q:** Why do `callClosure`, `awaitTask`, and `scopeTo` also exist in
  [[Evaluator]]? **A:** Because a caller that only wants to run something should
  not have to know there is a record. _Rationale:_ [[Eval Program]] and the loop
  forms reach these, and threading the record to them would spread a detail of
  this module's construction across two more. _Rejected:_ exporting only the
  record-taking forms.
- **Q:** Why extract path reading and qualified callee dispatch to `Pudu.Eval.Call.Path`?
  **A:** To satisfy file length contracts (< 500 lines) and separate AST identifier/member chain traversal
  from runtime function application and task/scope evaluation. _Rationale:_ path resolution is a self-contained
  read query on the environment with no dependency on closures or task execution.
- **Q:** Why fast-path `MemberExpression` on `StrValue` in `evaluateCall`?
  **A:** Repeated text method calls in tight loops (such as text scanning and tokenization) incurred significant heap allocation from intermediate `StringMethodValue` closures and redundant environment trait queries, leading to GC-induced superlinear scaling pauses.
- **Q:** Why does `scopeTo` store `length environment` beside the frames? **A:** A linked
  declaration's scoped environment is wholly module scope. _Rationale:_ recording that fact once
  keeps nested literal capture correct across root, dependency, and interactive callers.
  _Rejected:_ relying on whatever boundary the caller currently has. The rescoping rules, including
  functions nested in constants (#1137), are recorded in [[src/Pudu/Eval/Call/Scope]].

- **Q:** Run a body through the tree walker on every call? **A:** Not when the run compiles bodies.
  _Rationale:_ `closureOutcome` takes the body's `Prepared` value from [[Eval Compile Cache]], compiling
  it through `callCompile` on the first call, and runs its code on slots when it has a layout; a run without a cache keeps the tree walker.
- **Q:** Keep witnesses in a dynamic stack? **A:** No; in the frame, so a function literal created inside sees the right ones.

## Binary64 kernels

`dispatchCall` sends `FloatKernelBuiltin` to [[Eval Builtin Numeric]]'s `callFloatKernel` before
the decimal and effect cases. Grill Log — **Q:** route kernels through effects? **A:** No; they
are pure and must stay admissible wherever pure builtins are.

`LaneKernelBuiltin` goes to [[Eval Builtin Lanes]] beside it.

Resolved Grill Log (#828): prepare ordinary runtime function values before supplied
arguments and keep the resolved value across argument mutation. Both tree and
compiled call paths use this coordinator. Qualified dispatch and member-receiver
preparation remain in the next partition.

## Runtime member preparation (#828)

Resolved Grill Log: evaluate the receiver and capture its lending place once
before arguments. Select its method or read its function-valued field while
that receiver is held. Retain the selected invocation until the arguments are
available. Direct text dispatch keeps its existing precedence. Nominal-looking
paths with a local value follow this same preparation; qualified declarations
can still use the first evaluated argument for pure owner selection.
`prepareMember` selects the member while the receiver is held and returns the invocation to run once the arguments exist; `dispatchCall` invokes a callee the call machinery has reached, with its evaluated arguments. Compiled call sites use both, so receiver and argument evaluation keep their order.


## Resolved Grill Log for #876 — Interpreter callback values

Both ordinary calls and evaluated function application delegate callback
registration and unregister values to [[Eval Foreign Callback]].

## Resolved Grill Log for #876 — Callback dispatch

Foreign dispatch passes the ordinary call dispatcher back to the callback
adapter, so callbacks can invoke the same callable values. New workers
start without the parent's callback ancestry.

## Resolved Grill Log for #877 — Foreign loan settlement

Forward the places already resolved by argument evaluation to foreign dispatch. A mutable foreign loan uses the same destination as an ordinary mutable parameter.

## Declared methods under built-in names (#1409)

`ownedMethod` gives no declared method for a plain built-in name, so the built-in answers it. A member that carries a trait is looked up under that name and is the trait's method. Which method answers is decided by the name checking wrote, not by what the program declares at run time (#1409).

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Evaluator]] · [[Eval Program]] · [[Eval Loop]] · [[src/Pudu/Eval/Call/Scope]] · [[src/Pudu/Eval/Call/Enter]]

## Word-map cardinality kernel

`wordMapPopCount[K](Map[K, UInt64]) -> UInt128` is a pure wired-in reduction consumed by
[[Std BitSet]]. It counts payload bits independently of keys, including zero payloads, and avoids
entry-array materialization. The runtime checks UInt64 kind/range before conversion and reports
E7001 for invalid payloads or receiver, E7003 for wrong arity. Registration covers semantic names,
type signatures, installation, builtin naming and pure dispatch. No IO or FFI capability is required.

Resolved Grill Log: Use an explicit primitive rather than recognize a library function by name,
so shadowing and ordinary calls retain their meaning. Result width is UInt128; an Int-sized host
map cannot contain enough 64-bit words to overflow it. This remains unvalidated.

## Native word-map algebra

Four pure primitives `wordMapUnion`, `wordMapIntersection`, `wordMapDifference`, and
`wordMapSymmetricDifference` each take two Map[K, UInt64] values and return Map[K, UInt64].
Absent keys denote zero words; zero results are omitted. Shared keys retain the left key
representative. UInt64 payloads are validated in ascending key order, left input before right,
including entries the operation will discard. Invalid runtime values report E7001; wrong arity
reports E7003. Existing argument evaluation remains left to right. These names are installed,
typed and dispatched as pure primitives; Std.BitSet uses them directly.

The internal `WordOperation` enum selects `combineMaps`: tree-native mergeWithKey applies OR,
AND, AND-complement or XOR without interpreted callbacks or entry arrays. The evaluator validates both input maps first, then projects payloads during merging and
encodes directly into the final map. The input and result trees still hold boxed values; no
projected input tree or separately encoded output tree is constructed.

Resolved Grill Log: Validate all payloads before algebra so malformed values cannot hide in a
discarded branch. Drop all zero results, including unmatched zeros, for canonical sparse output.
No tests, builds, reviews or measurements run.

## Short-circuit word predicates

`wordMapIsSubsetOf` and `wordMapIsDisjointFrom` take two Map[K, UInt64] values and return Bool.
They consume `compareMaps` in [[Runtime Word Kernels]] with a fallible UInt64 projection. A lazy
ascending map fold visits left payloads and looks up corresponding right payloads; absent right
keys mean zero. Subset requires `left & complement right == 0`; disjointness requires
`left & right == 0`. Both return true for empty left input and stop at the first false block.
No entry array, projected map or result map is constructed. Worst-case work is O(n log(m+1)),
where n and m count left and right blocks. Tree nodes and payloads remain boxed.

Only visited payloads are validated, left word before matching right word. Unmatched right
payloads and blocks after the first counterexample are not inspected. This preserves STD's
short-circuit traversal; unlike algebra it is not a full-map validation operation. A visited
invalid UInt64 kind/range or non-map argument reports E7001; wrong arity reports E7003.
Registration includes names, types, installation and pure dispatch. STD delegates directly.

Resolved Grill Log: Do not swap inputs for disjointness even if the right map is smaller: the
left-first visitation and failure order are explicit. Keep the right fold lazy in its remainder
so a counterexample does not force later lookups. No tests, builds, reviews or measurements run.

## Native word-map member enumeration

`wordMapMembers[K](Map[K, UInt64]) -> Array[UInt64]` is a pure wired-in primitive consumed by
[[Std BitSet]]. It unpacks bits from sparse 64-bit blocks into an ascending array of member IDs,
dispatching via pure builtin dispatch without effect capabilities.

Resolved Grill Log: Include WordMapMembersBuiltin in `isHashingBuiltin` so it dispatches through
pure primitive dispatch rather than falling through to effect dispatch with E7012.

## Masked thread start

`spawnThread` forks its thread with asynchronous exceptions masked and unmasks them only inside the
`try` that records the thread's outcome. A thread cancelled in the instant between being forked and
entering its body therefore still writes its outcome slot, which is what lets `threadCancel` wait on
that slot and a later join answer rather than wait forever.

Resolved Grill Log: Fork unmasked and install the handler first thing in the body? No. _Rationale:_ an
interrupt delivered before the handler is installed kills the thread without a report, and a join on
it never returns. _Rejected:_ unmasked fork.

## Buffer and SwissTable call dispatch

Include `BufferAllocBuiltin`, `BufferReadU64Builtin`, `BufferWriteU64Builtin`, `BufferScanU64Builtin`,
`BufferCopyBuiltin`, `BufferSizeBuiltin`, `SwissTableEmptyBuiltin`, `SwissTableLookupBuiltin`,
`SwissTableInsertBuiltin`, `SwissTableDeleteBuiltin`, `SwissTableEntriesBuiltin`, and
`SwissTableSizeBuiltin` in `isHashingBuiltin` so they are routed through pure primitive dispatch.
`CsvRecordsBuiltin`, `JsonDecodeBuiltin`, `JsonEncodeBuiltin`, and `XmlDecodeBuiltin` are included on
the same grounds: each answer depends only on the arguments.

Resolved Grill Log: Route buffer and flat map operations through the pure builtin dispatcher
before effect handling to preserve compiler constant-folding and effect isolation.

## Low-level buffer extensions and vectorized column dispatch

Include `BufferReadI64Builtin`, `BufferWriteI64Builtin`, `BufferReadF64Builtin`, `BufferWriteF64Builtin`,
`BufferReadU32Builtin`, `BufferWriteU32Builtin`, `BufferFillBuiltin`, `BufferCompareBuiltin`,
`ColumnSumU64Builtin`, `ColumnMinU64Builtin`, `ColumnMaxU64Builtin`, `ColumnFilterGtU64Builtin`,
`ColumnProjectU64Builtin`, `ColumnSumF64Builtin`, `ColumnMinF64Builtin`, `ColumnMaxF64Builtin`,
`ColumnFilterGtF64Builtin`, `ColumnFilterLtF64Builtin`, `ColumnProjectF64Builtin`, `ColumnAddF64Builtin`,
`ColumnBitmapAndBuiltin`, `ColumnBitmapOrBuiltin`, `ColumnBitmapNotBuiltin`, `ColumnBitmapCountBuiltin`,
`ColumnSortIndicesU64Builtin`, `ColumnSortIndicesF64Builtin`, `ColumnBinarySearchU64Builtin`,
`ColumnBinarySearchF64Builtin`, `ColumnGatherU64Builtin`, and `ColumnGatherF64Builtin`
in `isBuiltinImmediate` so they evaluate immediately without task scheduling or effect handler interception.

### Resolved Grill Log
- **Q:** Route vectorized columnar reductions through IO effects? **A:** No; column operations are pure mathematical and projection transformations operating deterministically on unboxed memory.
- **Q:** Route bitmap boolean algebra through immediate evaluation? **A:** Yes; bitmap bitwise operations are pure register bit operations without runtime side-effects.
- **Q:** Are sorting and binary search operations immediate builtins? **A:** Yes; permutation index generation and binary search lookups operate on deterministic unboxed memory without external capabilities or thread yielding.

## Places

A call records the place each `&mut` argument, bare name, and receiver was taken from as a `Lent`. When the function it reaches declares `&mut` parameters, the body runs under `withFrameKeeping` and each such parameter's final value is stored back into its place after the body finishes, including through `return` and `?`. A receiver chosen by an element is read through its place so its index is evaluated once. See [[ADR-0022-lending-a-place]].

## Universal `toText` dispatch (#347)

`dispatchCall` and `applyFunction` call a `TextMethodValue` through `callDisplay` with its receiver
first, so `value.toText()` and `display(value)` share one rendering.

## Proven MultiMap forwarding

After arguments and callee resolution, callClosureLending may invoke the
transparent primitive recognized by [[Eval MultiMap]]. This skips parameter and
body frames in tree mode as well as compiled mode. Three supplied arguments,
no receiver/default/async/exclusive parameter, and captured builtin identity are
required. Wrong arity and lending use ordinary dispatch.

Resolved Grill Log: resolving the callee before applying the proof keeps caller
shadowing intact. Keep the existing argument/place refactor and all fallback
paths; no general closure inlining or evaluator mode substitution is introduced.

[[src/Pudu/Eval/Call/Scope]] computes a lazy MultiMap forwarding proof once when `scopeTo` attaches the
module capture. Dispatch reads that cached proof, preserving the original closure
identity and retained body. Calls with invalid arity keep ordinary binding errors.

The pre-existing argument/place extraction into [[Eval Call Argument]] and callback
record extraction into [[Eval Call Needs]] are included by the user's request to
commit all uncommitted work. Call re-exports CallNeeds and delegates argument and
receiver discovery, preserving its invocation behavior and keeping it below 500 lines.

## Lexical member admission (#471)

Delegate qualified-path admission to Eval Call Path for explicit type-applied dispatch. A nearer ordinary local takes the general member path; a witness or unshadowed module retains static dispatch. Remove the capitalization-only helper, preserving arguments, lending and chosen witnesses. Resolved Grill Log: path spelling cannot override lexical scope, and prepared calls already share this coordinator.

## Default scope (#639)

bindArguments takes the closure and evaluates a missing default under its
captured environment and witnesses, with the earlier parameters bound. Before,
it ran in the caller's frames, so a default naming its own module's constant
failed with E7001 or read a same-named constant of the caller.
Resolved Grill Log: grammar/pudu types defaults in the declaration's
environment; evaluation now agrees. Depth accounting is unchanged.
See [[Program Evaluation Tests]].
Delegate qualified-path admission to Eval Call Path for explicit type-applied dispatch. A nearer ordinary local takes prepareMember; a witness or unshadowed module retains static dispatch. Remove the capitalization-only helper, preserving arguments, lending and chosen witnesses. Resolved Grill Log: path spelling cannot override lexical scope, and prepared calls already share this coordinator.

## Positional sum owners (#761)

Applying an empty positional constructor retains its canonical owner while attaching arguments. Await unwraps only wired Result-owned Ok/Err values; a custom sum using those labels remains an ordinary successful task value.

Resolved Grill Log: identity comes from the declaration or native ABI, not a global short-tag registry. Keep labels, evaluation order, effects and wire bytes stable. See [[Positional Sum Owner Delivery]].

## Resolved Grill Log for Objective-C delegates

`callCallbackValue` takes the handler applier as a parameter, so a delegate method and an ordinary callback apply the handler the same way.

## Owned parameters (#1028)

Before a closure body runs, `adoptParameters` adopts the parameters checking marked, so a parameter that owns a value needing drop is dropped when the call's scope ends. `callClosureLending` is exported for the drop runner.

Resolved Grill Log: parameters are ordinary owned binders of the callee's frame; the caller's move facts decide whether the callee holds the only reference.
## Owned operands (#1028)

`evaluateCall` opens a temporary owner scope before preparing a by-value receiver and supplied arguments. Each marked operand is registered immediately after evaluation. Once the callable or constructor is selected and every argument has arrived, ownership transfers at the invocation boundary. An argument failure or a noncallable target leaves the temporary scope responsible for cleanup.

Resolved Grill Log: do not transfer before operand evaluation or runtime callability checks. After transfer, the callee's parameter scope owns the values even if the body stops.

## Numeric method calls (#1218)

A call on a numeric method value goes to `callNumericMethod` in [[Eval Builtin Numeric Method]], on both the direct call path and the dynamic call path, so the two cannot answer differently.

## Call trace on failure (#1336)

`callClosure` wraps the body of every closure call in `passing`, naming the function and the call site, so an aborting run reports the calls it passed through. A function that runs whole on a register machine reports itself once, since its own recursive calls stay inside that machine and are not wrapped one by one. Nothing is recorded while calls succeed. The record and its bounds are in [[Diagnostic Calls]] and [[Eval Env]].

Resolved 2026-12-24, refs #1336: argument values are never recorded, so a trace cannot carry a secret into logs.

`callAttempt` serves the two builtins that run an action on the calling thread: `attemptAction` and `attemptTracedAction`. Both share one body, so they cannot disagree about whether the action failed. `attemptAction` answers the message of a failure, as before. `attemptTracedAction` answers the pair of that message and the place from [[Eval Env]], which is empty when the run was given no sources. A run that finishes the action answers `Ok` in both.

## Function tiers (#1212)

`runClosure` tries three engines in order. First `tryEvalPureIntFn`, the machine-word call engine for a pure self-recursive platform-Int function. Then `tryTaggedFunction` in [[Eval Loop Tier]], which runs a closed module function that calls itself whole on the tagged VM, planned by [[Eval Vm Tagged Function]]. A call neither takes goes to the evaluator as before, through the depth check and the body's own evaluation.

Resolved 2026-12-15, refs #1212: the machine-word engine stays first because it covers the narrower case without allocation. That engine accepts platform-Int functions only, so the tagged function tier takes the calls it refuses, such as Float, Bool, and Str answers and array parameters.

## Entry of prepared bodies and per-site decisions (#1369)

`callClosure` tries [[Eval Call Enter]] first for a closure it admits: not async, no `&mut` parameter, a captured environment, a fixed layout, and exactly one argument per parameter. Every other call takes the general path. A call or method call decides once per site what its syntax settles, so the decision is not repeated on each entry.

A method call forms no joined key. Implementations are looked up by member name and then by owner (`fixedMembers`, see [[Eval State]]); the owner is compared as a value.

A module function or constant written by name is read once, when no local of the body can hide it. A local of the same spelling keeps the ordinary lookup.

`directEntry` answers, for a closure and the number of arguments given, the entry [[Eval Call Enter]] takes, or `Nothing` when the run or the closure does not admit it. `callClosureLending` enters through that entry when there is one and takes the general path otherwise.

Resolved 2026-12-25, refs #1369: the decisions come from syntax that does not change between entries, so values and diagnostics are unchanged.
