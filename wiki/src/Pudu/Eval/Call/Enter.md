---
type: module
path: "@root/src/Pudu/Eval/Call/Enter.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Call Enter]
---

# Eval Call Enter

## Purpose and interface

Enter a function whose body is already prepared. The arguments are written straight to the body's positions, and the environment changes once on the way in and once on the way out. The general call path remains the reference for every value and diagnostic; this path is a shorter route to the same result for the calls it admits.

- `entryOf` decides, for a closure, its prepared body, and the number of arguments given, whether the closure may be entered this way.
- `enterWith` runs an admitted closure with arguments that compiled code answers, each written to its position as it is evaluated.
- `enterGiven` runs an admitted closure with arguments already evaluated.
- `strayTransfer` reports a `break` or `continue` that reached the edge of a function, with the diagnostic the general path gives.
- `entersDirectly` answers whether this run allows the direct entry: no drops are installed, no work is being counted, and the call depth is within the limit.

## Algorithm and invariants

A closure is admitted when all of the following hold:

- it is not async;
- it has no `&mut` parameter;
- it has a captured environment;
- its prepared body has a fixed layout and was prepared for exactly the number of arguments given.

Everything else takes the general path. The general path remains the reference.

The following behaviour is the same on both paths:

- a failure carries the same call trace, recorded by [[Eval Env]];
- the depth limit diagnostic is left to the general path, so an over-deep call is reported exactly as before;
- `return` leaves the function with its value;
- `break` outside a loop is reported as before;
- type witnesses are reachable by name from the body;
- the caller's frames, slots, and call depth are restored after the call, on completion and on control unwind.

## Dependencies and consumers

Requires the prepared body from [[Eval Compile Cache]] and the environment operations of [[Eval Env]]. Consumed by [[Eval Call]], which tries the admitted path before the general path for a closure call.

## Negative logic

- No admission of an async function, a function with a `&mut` parameter, or a call with a missing or extra argument. Those calls keep their existing errors.
- No skipping of the call trace, the depth check, or the restoration of the caller's state.
- No second copy of the body's semantics. The admitted path runs the same prepared code the general path runs.

## Grill Log

- **Resolved 2026-12-25, refs #1369**
- **Q:** Why is the admission set this narrow? **A:** Each excluded case keeps its existing rule or error on the general path. Admission adds no new meaning.
- **Q:** Why change the environment only twice per call? **A:** Entry and exit are the points where the caller's frames, slots, and depth are replaced and restored.
- **Q:** Why does a call past the depth limit leave the direct path? **A:** `entersDirectly` answers no past the limit, so the general path reports the diagnostic as before.
- **Q:** Why are drops and counted work excluded? **A:** Those runs need the general path's bookkeeping, so `entersDirectly` answers no for them.

## Referenced by

[[src/Pudu/Eval/_MOC]] · [[Eval Call]] · [[CHANGELOG]]
