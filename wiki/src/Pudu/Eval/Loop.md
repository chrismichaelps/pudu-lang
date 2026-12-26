---
type: module
path: "@root/src/Pudu/Eval/Loop.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.55
depth_status: MEDIUM
coupling: 4.0
interface_stability: 0.8
tags: [module, medium, runtime]
aliases: [Eval Loop]
---

# Eval Loop

## Purpose

Run the looping forms, and iterate a value by the protocol its type implements.

## Interface

```haskell
data LoopNeeds = LoopNeeds
  { loopEvaluate :: Located Expression -> Evaluator Value
  , loopBlock    :: Located Block -> Evaluator Value
  , loopClosure  :: Closure -> [Value] -> Maybe Span -> Evaluator Value
  , loopTurn     :: [(Text, Value)] -> Evaluator (Either Unwind Value) -> Evaluator (Either Unwind Value)
  }

evaluateWhile, evaluateLoop, evaluateFor :: LoopNeeds -> Span -> ...
evaluateWhileLet :: LoopNeeds -> Span -> Maybe Text -> Located Pattern -> Located Expression -> Located Block -> Evaluator Value
sequenceMethods :: Value -> Evaluator (Maybe (Value, Value))
receiverOwners  :: Value -> Evaluator [Text]
```

### Governance

- A range is walked from its own ends rather than turned into an array first. The list is lazy, so a
  loop that breaks early reads only as far as it got and `for i in 0..20_000_000` allocates nothing
  up front — residency is flat across two orders of magnitude of range length. An unbounded range has
  no last value and so is not iterable, which the ordinary refusal reports.

- A loop's body is a block and a block holds loops, so what this needs of the
  evaluator **arrives as a record**. Three things: a condition is an expression,
  a body is a block, and a sequence's `advance` is a closure the program
  supplied.
- **A type that writes `Sequence` is iterated by it; a sum falls back to the
  payload its matched variant carries only when nothing does.** [[Type Check Iteration]]
  decides the binder's type in exactly this order, and taking the payload first
  made the two disagree — a binder the checker called `Int` held a variant.
- Positional sums carry canonical owner identity independently of their short label.
  `receiverOwners` uses that owner directly. Ownerless host values and legacy
  named payloads retain the short-tag registry fallback until their separate audit.
- **The compiler must terminate; a program need not.** A loop is bounded only
  while effects are refused, which is exactly when a `const` is being folded.
  A fixed step count applied to both is not a safety property — an input of any
  size needs more steps than any constant could allow.
- A break or a continue belongs to this loop when it named this loop's label,
  and is passed outward otherwise.
- When `while let` evaluates a subject that does not match its pattern,
  `releaseTemporary` drops the unmatched value if ownership checking marked
  the subject span as owning.

### Linkage

- **Requires:** [[Eval Env]], [[Eval Value]], [[Eval Match]], [[Eval Operator]].
- **Consumed by:** [[Evaluator]].

## Algorithm

Walk the body, read what the outcome means for this loop, and either continue,
stop, or pass the transfer outward. A sequence threads the state each `advance`
answers with.

## Negative Logic (Prohibited Paths)

- No importing [[Evaluator]] — the record is the path back.
- No typing. What a binder holds was decided by [[Type Check Iteration]]; deciding
  it again here would put one rule in two phases.

## Grill Log

- **Q:** May a short tag override a carried owner?
  **A:** No. Canonical identity selects the implementation directly; registry lookup
  remains only for legacy values without carried ownership. Same-named variants
  from different modules must never dispatch through one another's implementation.
- **Q:** Which owners does a receiver look under? **A:** A record or variant looks under `declaredOwner` of its own name and, for a variant, of its sum's; a built-in value under `nominalNameOf`. A variant named like a built-in type (`Str(Str)`) therefore never reaches the built-in `Str`'s implementations (#529).

- **Q:** Why does `receiverOwners` answer with two names rather than one?
  **A:** Because a value has lost its type. _Rationale:_ the checker holds
  `List` and looks up `List.begin` directly; the evaluator holds a `Cons` and
  nothing in the value says which sum it came from, so the declaration leaves
  that behind at install time and both names are tried. _Rejected:_ tagging
  every value with its owning type, which costs every value for a lookup few
  need.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Evaluator]] · [[Type Check Iteration]]

## Pure dependency-region kernel

Before ordinary while dispatch, attempt [[Eval Loop Kernel]]. Entirely
unsupported regions retain the existing loop unchanged. Both evaluators use the
same pure loop kernel for eligible scalar and MultiMap regions, including
closed parameter-only module functions whose complete bodies pass its proof.
Resolved Grill Log: preserve transfers and effect boundaries through whole-region
fallback; retain ordinary execution as the oracle for non-native library wrappers.

## Shared compile-time boundaries

[[Compile Time Limits]] supplies the existing depth/iteration constants to both
evaluation and derive residualization. Runtime loop policy and thresholds remain
unchanged. Resolved Grill Log: one phase-neutral declaration prevents nested
compiler expansion and ordinary constant evaluation from drifting apart.

## Positional sum owners (#761)

Owned positional sums dispatch only through the owner carried by the value. Legacy ownerless host values and named payloads retain their existing lookup path until the remaining #761 audit; a tag cannot override a carried owner.

## Loop tier record (#1212)

Each loop entry records the tier it ran on through [[Eval Loop Tier]]. An entry that the kernel or a register
VM takes records that tier. An entry that falls to the tree walker records `TreeWalker`. `while`, `loop`, and
`for` record it when no fast path takes the loop. `while let` tries [[Eval Loop Kernel]] first when no drop is active and the loop is unlabelled. A labelled
`while let`, or one entered while drops are active, walks the tree and records `TreeWalker`.

Resolved Grill Log: identity comes from the declaration or native ABI, not a global short-tag registry. Keep labels, evaluation order, effects and wire bytes stable. See [[Positional Sum Owner Delivery]].

## Named sum value foundation (#761)

Use carried named-sum ownership for direct and generic sequence method selection. Without a Sequence implementation, iterate stored field values under the same sum payload fallback as positional sums; declaration-order storage remains the construction caller’s invariant.

Resolved Grill Log: represent named sums independently of ordinary records and positional sums. Preserve existing field order and public labels. Source publication follows in its own tested partition. See [[Named Sum Value Delivery]].

## Declared owners named like built-ins (#529)

A declared type whose name a built-in value also answers to is keyed by [[Eval Declared Owner]]: `@Name` for its methods, records, sums, witnesses and qualified calls, the bare name for built-in values.

## Loops and drops (#1028)

The pure loop-region path is skipped while drops are active, so a loop that owns a droppable value runs the ordinary evaluator. `while let` and `for` binders adopt their pattern bindings before the body.

Resolved Grill Log: a region keeps its locals out of every scope, so it cannot run the drops a loop body owes. The tree loop keeps the ownership contract.

## Kernel fallback to the ordinary loop (#1212)

When a kernel runner returns `Nothing` (the VM arena would pass its 1 GiB cap, see [[Eval Loop Kernel]]),
the loop falls back to its own loop: the ordinary condition and body evaluation described above. The
fallback is whole-loop, so a partly executed region never leaks its writes.

## Names read once per function (#1363)

- The names a loop reads are worked out when the enclosing function is compiled, and the loop keeps that list. An entry of the loop does not scan its body again for names.
- An entry of the loop still reads the values of those names. Only the finding of the names is moved to compile time.
- The tagged engine keeps the packed inputs of the arrays it was entered with, for the duration of the run. See [[Eval Vm Tagged Inputs]].

Resolved 2026-12-25, refs #1363.

- **Q:** Why work out the names once and not at each entry? **A:** The body does not change between entries, so a scan at each entry gives the same list. Doing it at compile time makes an entry cost what the loop reads, not what the body contains.

## Turn bindings (#1369)

`loopTurn` runs one turn of a `while let` or `for` with the bindings its pattern produced. The tree walker passes `withFrame`, so each turn binds in a frame of its own. A compiled loop passes the compiled body's binder, which writes each binding to its slot when the body runs on slots and falls back to a frame otherwise. `while` and `loop` bind no pattern and do not use it. `let ... else` and destructuring `let` are not loops; they are bound in the block that holds them.

Resolved 2026-12-25, refs #1369.

- **Q:** Why a field rather than a call to `withFrame` here? **A:** This module does not know where a body keeps its locals. The caller decides, and the loop runs the same way in both cases. _Rejected:_ a flag that selects slots, which would make the loop read the layout itself.
