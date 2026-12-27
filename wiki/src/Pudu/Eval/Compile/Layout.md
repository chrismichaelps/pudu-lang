---
type: module
path: "@root/src/Pudu/Eval/Compile/Layout.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, performance]
aliases: [Eval Compile Layout]
---
# Eval Compile Layout
## Purpose
Decide whether a compiled body runs on slots, and where each of its parameters and locals sits.
## Interface
`slotLayout parameters body` answers a position for each parameter, each `let`, and each name a
`match` arm, an `if let`, a loop's pattern, a `let ... else` or a destructuring `let` binds, or nothing.
`boundNames body` answers, as a set, every name the body binds itself in any of those ways; the
compiler uses it to decide which names a local of the body may have.
## Governance and algorithm
A body gets slots when it binds at least one `let`, `match`, `if let`, `for`, `while let`, `let ... else`,
or destructuring `let` local, parameters are distinct,
no framed binder (the element of a compile-time `for`) shares a name with a slotted
binder, and `noNestedShadow` proves no inner scope reintroduces a name already active in an enclosing
scope. Lexically disjoint sibling scopes (such as separate `match` arms or `if`/`else` branches) safely
share the same slot index for a reused spelling, avoiding unnecessary fallback to name-based `MapFrame`
lookup while nested shadowing retains safe name lookup. A function literal inside the body is its own
body and is not looked into.
Unique spelling alone is insufficient: ordered access events must also prove
each slotted reference occurs after its binder and inside that binder's lexical
scope. Initializers precede their declarations. Branch, arm and block scopes
restore the previous active set on exit. A lambda contributes the existing
conservative reachable-name set at its capture point, without allocating its
own binders in the parent's layout. Record shorthand contributes a name read.
Unsafe layouts keep ordinary name-based execution, preserving outer captures.
Names bound by a loop's pattern, a `let ... else` or a destructuring `let` take a slot like a `match`
binder: the compiled code writes each value to its position, and each turn of a loop writes its binder
fresh. The element of a compile-time `for` is the one framed binder; it takes no slot and is read by name.
## Grill Log
- **Q:** Use pairwise duplicate scans for every body? **A:** Compare the binding
  inventory's count to a Set's cardinality. _Rationale:_ one pass over the
  binders finds a repeated name, while preserving original slot order. _Rejected:_
  quadratic `nub` on a large local inventory or sorting slot positions.
- **Q:** Does unique spelling prove a slotted name is already bound? **A:** No;
  validate ordered reads against active scoped binders before admitting slots.
  _Rationale:_ `let value = value + 1` inside a closure must read the captured
  value before introducing its local; reading its allocated slot yields unit.
  _Rejected:_ an initializer-only special case, stale values after nested scope
  exit, dynamic slot occupancy affecting only one evaluator, or zero-filled
  slots standing in for lexical bindings.
- **Q:** Track scopes so a shadowing body can still use slots? **A:** No. _Rationale:_ a fixed layout
  maps one name to one position, which is what lets the tree walker read a slot frame by name;
  shadowing already draws a warning, so few bodies are left out. _Rejected:_ a layout that changes
  as blocks open and close.
- **Q:** Give every body slots? **A:** Only one with a local of its own, until #1369 (see below). _Rationale:_ a body reading
  only its parameters, like a small recursive function, paid more to set up slots on each call than
  it saved; measured on `fib(27)` that was 0.36 s against 0.40 s.
- **Q:** Give `match`, `if let` and loop binders slots? **A:** Yes, in a body on slots. _Rationale:_ the
  compiled code matches those patterns itself, so it writes the bound values to their slots instead
  of pushing a frame and reading them back by name. A loop's turn writes its binder to its slot at
  the start of each turn, so no turn reads a value from an earlier one. See [[Eval Loop]].
- **Q:** Does a compile-time element take a slot? **A:** No; it is a framed name read by name, like
  a binder the tree walker keeps in its own frame. _Rationale:_ the loop binds its element fresh each turn, so a slot would hold a
  stale value; unrolling happens before compilation, so by the time layout runs the loop is ordinary
  code with an ordinary binder. _Rejected:_ a slot for the element, which the tree walker would
  never write.
## Referenced by
[[src/Pudu/Eval/_MOC]] · [[Eval Compile]] · [[Eval Env]]

## Parameter-only bodies (#1369)

A body whose only locals are its parameters now receives a layout. Its parameters take positions, and [[Eval Call Enter]] writes the arguments there directly. The other rules on this page are unchanged: distinct parameters, ordered reads, and `noNestedShadow` still decide whether a layout is admitted.

- **Q:** Why admit parameter-only bodies now? **A:** Entry through [[Eval Call Enter]] writes arguments to positions, and a layout supplies them.

Resolved 2026-12-25, refs #1369.
