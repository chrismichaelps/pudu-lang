---
type: handoff
status: ACTIVE
issue: 1028
aliases: [Drop Moves Unwind Delivery]
---

# Drop Moves Unwind Delivery

Architect → Backend Engineer → Test Engineer. Branch
`feature/1028-drop-moves-unwind` starts from `dev`. This pass owns
[[Type Ownership]], [[Eval Drop]], [[Compiler Lower Drop]],
[[Backend Drop Programs]] and the native frame drop table.

## Next action

Run the remaining full CI shards and request independent re-review of PR #1029 with the results. Do not claim 100% emission until the full suite and review are complete.

## Delivered

Checker: a whole-module ownership walk after types settle. A value needing drop
has one owner; a by-value use moves it, a read after a definite or possible
move is E4001, a partial move is E4002, an
explicit `drop` call is E4003, a holder, capture or module value is E4004, a
read-only temporary is E4005, a field store is E4006, an unbound droppable
pattern part is E4007 and a malformed `Drop` implementation is E4008, and taking apart a `Drop` type is E4009. The
moving uses and owning binders travel in the settled module as `::move` and
`::owned`.

Interpreter: owned locals, parameters and temporaries drop on `Done`,
`Unwound` and `Aborted`, newest first, with a type's own `drop` before its
parts. A replacement drops the old value before the store; `let _ = value`
drops immediately; a stop during cleanup still runs the remaining drops.

Native: one glue function per needs-drop type and a per-function drop table
that runs before frames unwind. `dropSuccessPrograms` and `dropStopPrograms`
match interpreter traces, the success corpus is counted for allocations, and
`OwnershipSpec` asserts the code, span, message and help of E4001–E4012.
Async functions and async lambdas hand owned parameters to their task, which
drops them when it ends. Review fixes add E4010 (an owning task is awaited
where it is made), E4011 (a type that needs drop cannot stand for a type parameter), and
payload-free variants of sums that need drop build. A second independent review
found call-shape bypasses (function values, qualified calls, method type
parameters, borrows); E4011 is now decided at every instantiation of a generic
value, which closes them. A third review found the ways a value can be dropped
twice: a dereference or a pattern over a borrow moved one out of its owner
(E4012), and a trait default could stand for a type that needs drop, which is
now refused at the implementation that inherits it. The same review found a
false refusal: an awaited result that needs drop belongs to the scope that
awaited it, and is dropped when that scope ends. A follow-up identity audit
found that punctuation sanitization could alias drop glue for nominal types
`M.A_B` and `M_A.B`; the glue key now retains the exact structural type
identity, and the multi-module conformance corpus covers distinct drop
behavior for both types.

## Referenced by

[[handoffs/_MOC]] · [[NATIVE-EMISSION]] · [[NATIVE-OWNERSHIP]] · [[Type Ownership]] · [[Eval Drop]] · [[Compiler Lower Drop]]
