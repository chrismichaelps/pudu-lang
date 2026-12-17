---
type: module
path: "@root/src/Pudu/Eval/Call/Scope.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime]
aliases: [Eval Call Scope]
---

# Eval Call Scope

## Purpose and interface

Give every function a declaration holds the environment its module declared. Linking attaches the declaring module's frames to each function that has none yet, so a name the function reaches resolves in its own module wherever the call starts.

```haskell
scopeTo :: [Map Text Value] -> Value -> Value
```

`scopeTo environment` returns a function that rescopes one value. The module's `Captured` record is built once per declaration scope, not once per value. It carries the module frames, their exact height, and the boundary; every function linked to that module shares the same record. [[Eval Call]] re-exports `scopeTo`, so existing importers of the call module are unchanged.

## Algorithm and invariants

- A function value whose closure has no captured environment receives the module's `Captured` frames. Its MultiMap forwarding proof is recomputed from the rescoped closure, so the proof and the captured environment agree.
- A function nested in a constant is rescoped too. The walk covers tuples, arrays, ordered map entries, hash-map buckets, record fields, sum payloads, and named sum fields.
- The walk is internal `rescope :: Value -> Maybe Value`. `Nothing` means the value holds no unattached function. The parent keeps the original value, so a text or number table is inspected once and shared with the constant that holds it.
- A value that changes is rebuilt along its spine only. Siblings that do not change are reused as they were.
- A closure that already carries a captured environment is returned unchanged. A lambda keeps what it captured where it was written, not the module it ended up in.

## Dependencies and consumers

Requires the MultiMap primitive detector and the runtime value types (`Captured`, `Closure`, `Frame`, `Value`). Consumed by [[Eval Call]], which uses it when a declaration is linked.

## Negative logic

- No evaluation of any expression and no change to evaluation order.
- No copy of a value that holds no unattached function.
- No rescope of a closure that already has a captured environment, even when the caller's module differs.
- No import of [[Eval Call]] or of the evaluator. The module is a pure transformation of values.

## Grill Log

- **Q:** Why does the shared capture record need the environment's height? **A:** Entering it installs
  the module frames, so the count must describe those frames rather than the caller's stack. The
  height is the environment's own length at the moment the record is built. _Rejected:_ measuring
  the frames again whenever a linked function is called.
- **Q:** Why must nested functions be rescoped, not only top-level declarations? **A:** Issue #1137: a private function stored in an exported constant table ran in the caller's frames, so `Option.isSome` failed with E7001 at runtime even though checking passed. The constant's initializer reads the function before linking gives it an environment, so the attachment has to reach into the constant's value. _Rejected:_ rescoping only a function-valued declaration, which left every function reached through a table, tuple, or record unscoped.
- **Q:** Why does `rescope` return `Maybe`? **A:** A large constant of text or numbers should stay the same storage. `Nothing` says "no unattached function here", so the parent keeps the original value and no copy of an unchanged table is made. _Rejected:_ always rebuilding the value, which copies every constant table at link.
- **Q:** Why did scoping move out of `Call.hs`? **A:** `Call.hs` exceeded the 500-line target. Scoping is a linking concern with one responsibility, separate from call dispatch and task evaluation. Moving it lets [[Eval Call]] keep only the call coordinators and re-export `scopeTo` for its existing importers.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Call]] · [[CHANGELOG]]
