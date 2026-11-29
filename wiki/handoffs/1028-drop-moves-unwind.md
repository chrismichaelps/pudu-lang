---
type: handoff
status: ACTIVE
issue: 1028
aliases: [Drop Moves Unwind Delivery]
---

# Drop Moves Unwind Delivery

Architect → Backend Engineer → Test Engineer → Forensic Guardian. Branch
`feature/1028-drop-moves-unwind` starts from `dev`. This pass owns
[[Type Ownership]], [[Eval Drop]], [[Compiler Lower Drop]],
[[Backend Drop Programs]] and the native frame drop table.

## Next action

Record the independent Language Architect and Forensic Guardian reviews on PR
#1029, with the repairs this pass made after their findings, and merge only
once both approve. The ledger's promotion and the README marker stand on
those reviews.

## Reviews

- **Language Architect.** The independent semantic review identified three
  blocking findings: (1) unmatched owned subjects in `if let`, `let ... else`,
  and `while let` were not dropped on the non-matching branch; (2) default
  parameter expressions (`parameterDefault`) bypassed ownership checking and
  `::move`/`::owned` marking; and (3) qualified calls omitted `consumeOwned` on
  their arguments, leaking earlier owned temporaries on early exit. All three
  are repaired across `Type/Ownership.hs`, `Eval.hs`, `Eval/Loop.hs`, and
  `Compiler/Lower/Match.hs` with two-engine drop/leak regression coverage in
  `DropPrograms.hs` and diagnostic coverage in `OwnershipSpec.hs`.
- **Forensic Guardian.** The source/wiki-parity review found that the refusal
  scanner matched only literal messages, so the interpolated lowering refusals
  and the frame lowering's own faults were outside the inventory; that the
  per-area family counts did not agree with the page's own comparison table;
  that the audited surface stopped before the frame lowering; that the gate
  accepted a stale inventory row; and that four mirrors did not describe the
  code they mirror. Each is repaired: the scanner now reads a message written
  as a literal or interpolated, audits the frame lowering beside the emitter
  and the source lowering, compares the inventory by equality, checks the
  per-area counts against the comparison table, and the four mirrors record
  the fast-form exclusions, the release layout, the export call shape and the
  two refusal gates. The audit now carries 283 branches in 268 kinds across 49
  sites and 53 families.

## Found by the whole-language program

A program that uses the whole language in one file found two native defects the
corpus had not reached:

1. A lambda's parameter that carries the same name as an enclosing binding was
   captured as the enclosing copy, and the capture was bound over the parameter.
   The lambda answered with the enclosing value — `11` where the interpreter
   answered `6` — and refused to compile when the two names had different types,
   because the comparison it held was between an `Int` and a `Str`. The lowering
   now keeps a parameter's name to the parameter, the closure programs carry the
   same spelling, another type and a lambda inside a lambda, and the
   whole-language program builds natively and answers exactly as the interpreter
   does.
2. When an earlier operand of a record, tuple, sum, or call evaluated an owned
   temporary and a later operand exited early via `?`, `return`, `break`, or
   `continue`, `captureOwnedOperands` had already emptied the temporary's
   adopted local via `CoreTakeLocal` into a fresh local that the early exit's
   `droppingAll`/`droppingLoop` did not see, silently skipping the earlier
   operand's drop. `captureOwnedOperands` now unwraps owned temporary
   `CoreBlockValue`s and keeps their already-adopted local live across later
   operands, and [[Backend Drop Programs]] covers `?` unwinds across records,
   tuples, sums, and calls.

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

## Audit closure (#1028)

- The ownership documents describe the transfer list. The removed
  32-position transfer mask survives only as a rejected alternative in the
  runtime's Grill Log.
- The native callback runtime refuses no argument count: thirty-two cells
  live on the C stack, a wider call allocates the array on the heap and
  releases it as soon as the callee's frame holds the arguments. A foreign
  callback at the bridge's declared width (the context and thirty-one values)
  is answered identically by the interpreter and the native build.
  [[Backend Frame Runtime]] · [[Foreign Callback Signature]].
- [[Native Refusal Audit]] compares every explicit refusal branch in the
  native compilation path with the coverage ledger: the inventory is
  generated from the sources, every site names the ledger area that owns it,
  and a gate fails when a branch appears that the page does not record. Every
  area's ordinary surface is admitted; the remaining branches are shape
  boundaries and internal invariants.
- A call that gives a `dynamic Trait` parameter a value with another runtime
  layout gets a native copy of the callee; that copy holds the concrete
  value while the body's facts still name the trait's sum. The receiver is
  put back in its variant before the dispatch match, so the native build
  answers the dynamic call as the interpreter does. A mutable receiver holds a
  choice of the concrete types assigned to it, so the same copy reads a
  choice; each alternative of that choice is the variant of the type it
  carries, and the dispatch match reads the trait's own variants.
  [[Compiler Lower Dynamic]] · [[Compiler Lower Method]] ·
  [[Compiler Lower Method Value]].

## Validation

- `bash test/gates.sh` — every gate passes, including the two refusal-audit
  gates and the native parity gate over the corpus.
- `node scripts/native-refusals.mjs --check` — every refusal is classified
  (283 branches in 268 kinds across 49 sites, 53 families).
- `node --test test/native-refusals.test.mjs` — the scanner's own branches,
  drift, stale-row, count and command-line contracts pass.
- `cabal build all --enable-optimization=2 --ghc-options='-Werror'` — builds
  with no warnings.
- The native build of the corpus agrees with the interpreter on standard
  output and exit status.

## Follow-up after the merge

The whole-language fixture (`test-fixtures/language/EntireSyntax.pudu` with
its mirror) needs the `Drop` support this branch adds, so it lands on a fresh
branch from `dev` once #1029 merges, and then runs through the native parity
harness beside the interpreter.

## Referenced by

[[handoffs/_MOC]] · [[NATIVE-EMISSION]] · [[NATIVE-OWNERSHIP]] · [[Type Ownership]] · [[Eval Drop]] · [[Compiler Lower Drop]] · [[Native Refusal Audit]]
