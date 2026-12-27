---
type: module
path: "@root/src/Pudu/Type/Unify.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.6
depth_status: MEDIUM
coupling: 2.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Unify]
---

# Type Unify

An applied constructor variable matches a named application only at the same
complete argument count. The selected head is the bare named constructor;
no leftover prefix arguments form a partial constructor. Resolved Grill Log:
ADR-0014 forbids partial applications in inference as well as written bounds.

- **Two restricted functions agree when they require the same abilities and the functions underneath
  them agree.** Exactly the same set, in both directions. One requiring more cannot stand where less
  is expected — that is the laundering this exists to stop — and one requiring less cannot stand
  where more is expected either, because the caller was written to grant what the expected type
  asked for. Whether a set may narrow is what capability variables would answer.

## Purpose

Own making two types equal or explaining why not for [[Type Check]].

## Interface

The exported signatures are the module header's export list.

### Governance

- A concrete type widens into a dynamic one when it implements the trait. `unify` is already oriented — its message names the expected type first — so a widening can only happen where a dynamic type was asked for. The reverse would be a narrowing, which needs a `match`, not an assignment.

- A mismatch whose two types differ only by a borrow names the operator that closes the gap: `*` to read the value, `&` to pass a reference. The language converts in neither direction on its own, so the reader has to know which way to write it.

- Nominal types are equal by declaration identity and equal arguments; tuples, functions, and references are structural, matching [[architecture/SEMANTICS]].
- `Never` unifies symmetrically in `unify` for unreachable control-flow joins, while directional `expect` enforces that a `Never` value fits any expected type but a declared `Never` admits only `Never` (recursing covariantly into `NominalType`, `AppliedType`, `TupleTypeValue`, `ReferenceTypeValue`, `RestrictedType`, and function returns, and contravariantly into function parameters). The error type absorbs so one mistake never cascades.
- An absent annotation becomes a fresh inference variable rather than a default, because defaulting would decide something the reader did not write.
- A type alias expands transparently; a declared generic parameter stays rigid inside the declaration that introduced it.
- Diagnostics use the `E3xxx` family and name the expected type first, because that is the one the reader declared.
- When two unequal nominal identities render with the same short name, the mismatch qualifies both with their declaring modules so the diagnostic never says only `expected Hidden, found Hidden`.

- **A variable solved to another variable is pointed at what the chain ends in.** Solving `a` to `b` and then `b` to `c` leaves a chain, and every reader walked all of it; a variable per literal made the chains grow as a body did. Writing the end back where it was found means each link is followed once however many asks end in it, and the occurs check is what says there is an end to reach.
- **The same has to be done in [[Type Env]] as well, not instead.** Two things walk these chains — this one, which goes through the checker's state, and `resolveFinal`, which is an ordinary function and cannot write anything back. Shortening either alone leaves the other walking the same chains, which is why neither showed a gain until both were in.

### Linkage

- **Requires:** [[Type Value]], [[Type Readable]], [[Syntax Tree]], [[Diagnostic Model]].
- **Consumed by:** [[Type Check]].

- `readableOwner :: NominalId -> Checker Text` names a declared type in a message, or shows the fields of a shape no program names. Missing members, assignments to a field that is not `mut` and values that cannot be iterated use it.

## Algorithm

Dynamic widening records a complete concrete obligation for [[Type Trait Proof]]
at the ordinary post-inference boundary. An integer field can settle before its
conditional capability is tested. Failure retains E3032; specialized or conditional
implementations cannot admit an incompatible application by owner alone.

- **Q:** Prove conditional widening immediately? **A:** No; retain the obligation
  until body inference settles. _Rationale:_ Box{held: 1} initially contains a fresh
  literal variable, whose Ready implementation becomes knowable only after
  settlement. _Rejected:_ rejecting a valid literal or defaulting it prematurely.

Direct structural recursion over the type or syntax shape, with the checker's substitution consulted whenever a variable is reached.

## Negative Logic (Prohibited Paths)

- No subtyping beyond `Never`, no implicit numeric conversion, no trait resolution, no defaulting of unsolved variables, and no evaluation.

## Edge Cases

- An occurs-check failure reports `E3002` rather than building a type that contains itself.
- Same-basename private types from different modules report their canonical qualified keys in `E3001` while ordinary diagnostics retain concise type spelling.

## Depth

DEPTH 0.6 (MEDIUM). It keeps one concern out of [[Type Check]], which the delivery rules cap at 500 lines.

## Grill Log

- **Q:** Why a separate module? **A:** Because the checking walk is already deep, and formation, unification, and state are independently testable concerns. _Rationale:_ the split follows a real seam rather than a line count alone. _Rejected:_ one large checker file.
- **Q:** How are generated record names shown in a type mismatch? **A:** Through [[Readable]], as their fields. Refs #1173.

## Resolved Grill Log for #877 — Direct nullable loans

Compare nullable loan ordinals before unifying function signatures so a regular function type cannot erase a foreign call restriction.

Resolved Grill Log (#1277): a variable that stands for an integer literal refuses a type no integer can be, at the use, and the literal keeps its own type. _Rationale:_ the literal's type comes from its own text, so the conflicting use is the place to report. _Rejected:_ reporting at the literal.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check]]
