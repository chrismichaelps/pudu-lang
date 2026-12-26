---
type: module
path: "@root/src/Pudu/Eval/Compile/Cache.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Compile Cache]
---
# Eval Compile Cache
## Purpose
Keep each compiled body for the length of a run, so a body is compiled on its first call only.
## Interface
`compiledBody cache bodySpan compile` answers the cached `Prepared` value for the body at `bodySpan`, or runs
`compile` and stores its result. The cache is an `IntMap` from the offset where a body starts to the bodies
that start there, each with its span.
## Governance and algorithm
The cache belongs to a program's run and is shared by its threads, so it is updated atomically;
two threads that compile the same body at once both answer a correct compilation and one is kept.
Compile-time evaluation has no cache and runs the tree walker.
## Grill Log
- **Q:** Keep the cache inside the compiler module? **A:** No. _Rationale:_ calls read it, and the
  compiler compiles calls; a separate module is what lets both depend on it without a cycle.
## Referenced by
[[src/Pudu/Eval/_MOC]] · [[Eval Compile]] · [[Eval Call]]

## Prepared bodies (#1369)

The cache holds a `Prepared` value per body: its layout and its code. The key is the position where the body starts; the few bodies that start at one position in different sources are told apart by their whole span. A body whose only locals are its parameters is stored with a layout as well.

Resolved 2026-12-25, refs #1369.

- **Q:** Why key by the start position? **A:** The position identifies one body in nearly every case, so a lookup is one integer key and a comparison of spans. _Rejected:_ a key that compares syntax.
