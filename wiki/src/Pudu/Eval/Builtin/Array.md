---
type: module
path: "@root/src/Pudu/Eval/Builtin/Array.hs"
fidelity: Active
domain: "[[Execution Result]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.9
tags: [module, medium, runtime]
aliases: [Eval Builtin Array]
---

# Eval Builtin Array

## Purpose

Implement built-in method dispatch on array values, including element access, mutations, reversals, slices, joining, and higher-order callbacks (`map`, `filter`, `reduce`).

## Interface

```haskell
type Apply = Span -> Value -> [Value] -> Evaluator Value

callArrayMethod :: Apply -> Span -> ArrayMethod -> Value -> [Value] -> Evaluator Value
```

## Governance

- `callArrayMethod` takes the `Apply` capability because only it invokes caller-supplied functions (`map`, `filter`, and `reduce`).
- Higher-order callbacks use `acceptByFunction` to evaluate boolean predicates strictly before mutating or appending to the accumulator.
- `ArrayJoin` uses a pure `foldr collectText` over the underlying sequence, avoiding per-element evaluator monadic actions (`mapM asText`) and allocating text pieces directly before intercalating with the separator.
- Non-array receivers report `E7001` ("not an array").
- Out-of-bounds index operations report `E7004` ("index out of range").
- Arity mismatches report `E7003` with actionable guidance.

## Linkage

- **Requires:** `Pudu.Eval.Array`, `Pudu.Eval.Env`, `Pudu.Eval.Value`, `Pudu.Source`, `Data.Text`.
- **Consumed by:** `Pudu.Eval.Builtin`.

## Negative Logic (Prohibited Paths)

- No string or collection method dispatch here; those belong to `Eval.Builtin.String` and `Eval.Builtin.Collection`.
- No operating system effect execution; effects belong to `Eval.Effect`.

## Grill Log
- **Q:** Add a native `sortBy`? **A:** Yes. _Rationale:_ sorting in Pudu interpreted every merge
  step. `sortBy` runs [[Eval Sort]] and calls only the comparison through the evaluator; a
  comparison answering anything but a Boolean is `E7001`.
- **Q:** Why extract array methods into a dedicated submodule? **A:** `callArrayMethod` carries the only `Apply` capability parameter and represents ~100 lines of self-contained higher-order dispatch logic, isolating evaluator callback dependencies from pure primitive operations.
- **Q:** Why use `foldr collectText` for `ArrayJoin` instead of `mapM asText`? **A:** Calling monadic evaluator actions for each element in an array forces unnecessary bind/return allocations and execution overhead during HTML rendering and string generation loops. A pure fold extracts the `Text` values in a single pass without evaluator monad cycles.

## Large integer sorts (#1325)

Sorting more than 65536 integers uses the call the scheduler does not wait for. The sort runs in
[[Eval Vm Engine]] on a helper thread, while the asking thread waits for the result, so other threads
that allocate can continue during the sort.

Resolved 2026-12-24, refs #1325.

- **Q:** Why does the sort leave the scheduler free above 65536 integers? **A:** A sort of that size runs
  long enough that a thread which cannot be paused would stop every allocating thread for its whole length.

## Tuple parts and array items (#1408, #1409)

`at`, `first` and `last` are built-in array methods. `first` and `last` of an empty array are `None`, and `at` is `None` for any position outside the array (#1408).

## Referenced by

[[Eval Sort]] · [[Eval Vm Engine]]

## Whole-array callbacks (#1357)

`map`, `filter`, and `reduce` try [[Eval Loop Callback]] first, when the array has at least 16 elements and the callback is a function literal or declaration. `Nothing` from that module leaves the call to the code above, so the evaluator runs the callback and reports its faults as before.
