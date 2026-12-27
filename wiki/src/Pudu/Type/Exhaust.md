---
type: module
path: "@root/src/Pudu/Type/Exhaust.hs"
fidelity: Active
domain: "[[Pudu Type]]"
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.55
depth_status: MEDIUM
coupling: 3.0
interface_stability: 0.8
tags: [module, medium]
aliases: [Type Exhaust]
---

# Type Exhaust

## Purpose

Check that a match covers every value its scrutinee can take, and that no arm is unreachable.

## Interface

### Signatures

```haskell
checkExhaustive :: DeclaredTypes -> Span -> Type -> [Located MatchArm] -> Checker ()
```

### Governance

- A guarded arm never contributes to coverage. Its guard may be false, which is exactly the rule [[architecture/SEMANTICS]] states, and treating it as covering would accept a match that fails at run time.
- Coverage is decided only where it is decidable: a closed sum and `Bool` are enumerated, tuples are checked by correlated pattern-matrix specialization, and an open domain such as `Int` or `Str` is covered only by an irrefutable arm. Nothing here pretends to enumerate an infinite domain.
- One arm covers an entire constructor when its payload patterns bind rather than test; tested payloads can cover it collectively only when their correlated rows exhaust its actual payload types. `case Ok(1)` alone leaves `Ok` uncovered.
- A missing case is `E5001` and names what is missing, because a list of remaining constructors is what the reader needs to act.
- An arm after one that already matches everything is `W5001`, a warning rather than an error: unreachable code is a mistake worth reporting but not a reason to refuse the program.
- **An arm whose values an earlier arm already took is the same `W5001`**, with a help line saying which of the two happened. Writing `case Red` twice is a live-looking case that never runs, exactly as an arm after a wildcard is, and a reader who wrote one wants to hear about it as much as the other.
- Only a test whose whole extent is one name or one literal is recorded as taken. `case Ok(1)` names part of `Ok`, so it takes nothing and a later `case Ok(n)` stays reachable — the same rule that already stops `case Ok(1)` from claiming coverage.
- An alternative takes what its branches take, and only when every branch is nameable. `case Red | Green` takes both, so a later `case Red` is dead; a later `case Green | Blue` is not, because it names something new.
- **Naming a variant is a test, not a binding.** `case Circle{radius}` matches one variant of several, so it is refutable and covers `Circle` only when its fields bind rather than test — the rule `case Ok(1)` already followed. A record type's own `case Boxed{value}` names no variant and stays irrefutable, which is what it has always been.
- Record-pattern refutability uses checker-local complete-span facts captured once per match, preserving named-sum tests and subject-sensitive dynamic narrowing.
- A guarded arm takes nothing, for the reason it covers nothing. It may still be reported unreachable, because an earlier unguarded arm that took its pattern leaves no value for the guard to run on.
- Checking runs after the arms have been typed, so a scrutinee whose type failed produces no coverage complaint on top of the type error.
- Closed sum domains are keyed by canonical `NominalId`, not the displayed basename, so imported sums with the same declaration name retain distinct constructor sets.

### Linkage

- **Requires:** [[Type Env]], [[Type Check Pattern]], [[Type Unify]], [[Type Value]], [[Syntax Tree]], [[Type Check Pattern Spec]], [[architecture/SEMANTICS]].
- **Consumed by:** [[Type Check]].

## Algorithm

For a tuple, expand its members into correlated typed columns and recursively specialize whole rows by booleans and canonical constructors, retaining every remaining column; a row with an open-domain head contributes only when that head binds. For other subjects, resolve the scrutinee's type, walk the arms once carrying what earlier unguarded arms have taken and whether one of them matched everything, then either enumerate the constructors of a closed domain and name what the unguarded arms do not cover, or require an irrefutable arm for an open one.

Coverage of one constructor is collective rather than per-arm. A payload that binds covers the constructor outright, which is what a single arm has always done. A payload that tests covers it when the arms naming that constructor exhaust the payload between them — the same question asked one level down. That is what makes `Ok(true)` with `Ok(false)`, and `Ok(None)` with `Ok(Some(x))`, cover `Ok`, while `Ok(1)` alone still does not.

Nested coverage carries the actual instantiated subject types alongside pattern rows. For each constructor, `lookupVariantIn` reads payload types under the column's canonical owner, and `substituteRigid` applies the owner's parameters to the column's concrete arguments. Tuple members and constructor payloads become new correlated columns. An unrelated constructor spelling can neither remove coverage nor provide it. This is the same owner-directed lookup that typing already uses.

## Negative Logic (Prohibited Paths)

- Both tuple members and positional constructor payloads are checked as correlated typed matrix columns. `C(true, true)` with `C(false, false)` leaves the mixed pairs uncovered. Never infer a nested domain or payload shape from a globally loaded constructor basename.
- No usefulness analysis beyond the irrefutable-arm and already-taken rules, no range or literal-domain reasoning, no reachability across guards, and no rewriting of the match. A pattern that binds part of what it matches spans more values than any key could stand for, so nothing is claimed about it in either direction.

## Edge Cases

- A subject whose type is still an inference variable, such as a literal without a written type, needs an irrefutable arm when every arm is a wildcard, a binding, a literal or a range. The report is `E5001`, "match does not cover every value", and names no type because none is settled. An arm that names a constructor, a record, a tuple or a sequence would have settled the type, so when one is present the type error it caused stands alone. A match with no arms is left alone.
- A nested pattern is judged only by whether it binds or tests, so a deeply structured arm never claims more coverage than it has.
- Two modules may each declare `ResultLike`; exhaustiveness reads the constructor set owned by the scrutinee's canonical module-qualified identity rather than whichever basename was collected last.

## Depth

DEPTH 0.55 (MEDIUM). It hides refutability, guard handling, and domain classification behind one call.

## Grill Log

- **Q:** Which owner defines a nested constructor's domain when unrelated modules declare the same name? **A:** The actual instantiated subject type at that matrix column. Read `lookupVariantIn` under its canonical owner and substitute the concrete type arguments into the payload. _Rationale:_ global `Null`, `Boolean`, or `Text` names depend on which unrelated module was loaded and reject correct Option matches when Std.Json is imported. _Rejected:_ reading the domain from written constructor basenames; load-order tie-breaks (#378).

- **Q:** May tuple coverage be decided by covering each member independently? **A:** No; specialize complete rows for each constructor or boolean and retain every remaining member. _Rationale:_ `(Some(_), Some(_))` and `(None, None)` cover both individual Option domains but miss two combinations. Tuple members and positional constructor payloads expand into typed columns; wildcard columns expand into wildcard payloads. Guarded rows are excluded. _Rejected:_ independent-column union; requiring a wildcard for every tuple (#377).

- **Q:** Should a guarded arm count toward coverage? **A:** No. _Rationale:_ the guard decides at run time, so counting it would let a program pass the check and still find no arm. _Rejected:_ counting guarded arms; requiring guards to be total.
- **Q:** Enumerate integer ranges? **A:** No; an open domain needs an irrefutable arm. _Rationale:_ range arithmetic over every integer type is a decision procedure this slice does not have, and a wrong answer here rejects valid programs. _Rejected:_ interval reasoning; treating a literal set as closed.
- **Q:** Why does a repeated case take two forms of the same warning rather than a new code? **A:** Because it is the same mistake to the reader. _Rationale:_ both are a case that looks live and never runs; what differs is how it came to be dead, which is what the help line is for, and a second code would make a reader learn two names for one thing. _Rejected:_ a distinct `W5002`; silence on repeats.
- **Q:** Why does a record pattern need to ask what its name is? **A:** Because the same syntax means two things. _Rationale:_ before variants could name their payload, a record pattern only ever named a record type and was rightly irrefutable; once `case Circle{radius}` became writable, treating it the same way declared a two-armed match exhaustive and reported its live arms as dead. _Rejected:_ a separate pattern form for variants; assuming refutable everywhere, which would break every record match.
- **Q:** Why record only whole names and whole literals? **A:** Because those are the tests whose extent is exactly known. _Rationale:_ deciding that `case Ok(1)` and `case Ok(n)` overlap needs the payload's domain, which is the same decision procedure this module already declines to have for ranges — and being wrong here reports live code as dead. _Rejected:_ structural subsumption over nested patterns.
- **Q:** Why is coverage of a constructor decided across arms rather than in one? **A:** Because that is where the answer lives. _Rationale:_ `Err`, `Ok(None)`, `Ok(Some(x))` covers every value a `Result[Option[T], E]` can take, and refusing it is a false positive on correct code — one that costs a nesting at every call site that meets it, which is what four sites in `Std.Db` had already paid. Asking per arm can only ever see `Ok(None)` on its own. _Rejected:_ per-arm coverage; a wildcard as the answer.
- **Q:** What happens where the answer is not certain? **A:** Not covered. _Rationale:_ a false positive costs a wildcard nobody needed; a false negative accepts a match that finds no arm at run time, which is the failure this module exists to prevent. _Rejected:_ guessing in either direction.
- **Q:** Error or warning for an unreachable arm? **A:** Warning. _Rationale:_ the program's meaning is well defined, and the dead arm is a mistake to point out rather than a reason to refuse. _Rejected:_ hard error; silence.

## Variants

- Usefulness analysis over nested patterns and literal ranges extends this module once the decision procedure is worth its weight.

## Referenced by

[[src/Pudu/Type/_MOC]] · [[Type Check]] · [[architecture/SEMANTICS]]

## Constructor pattern ownership (#761)

checkExhaustive receives DeclaredTypes. TakenConstructor includes canonical NominalId plus label; resolve through variantForPath so aliases agree and unrelated declarations differ. Unknown owners contribute no taken key. Preserve guards, alternatives and all correlated matrix checks.

Resolved Grill Log: preserve declaration identity through checking, executable projection and usefulness; no per-match span lookup. See [[Constructor Pattern Owner Delivery]].

## Record pattern identity (#761)

Use the captured checker-local pattern-test span set for record irrefutability, including nested fields. Remove global basename-based record classification. Ordinary record taken keys use canonical owner and an empty variant tag; sum variant keys keep canonical owner and label. Preserve correlated payload matrices, guards and alternatives.

Resolved Grill Log: canonical identity and subject-sensitive refutability must agree before evaluation. See [[Record Pattern Owner Delivery]].

## Sequence coverage (#1143)

A column whose type is an array is covered length by length. Let F be the length of the longest sequence pattern without `..`, and V the most elements any pattern with `..` names before and after it. Every length below N = max(F + 1, V) is checked exactly, and length N stands for every longer length: no pattern without `..` reaches it, and a pattern with `..` answers each longer array the way it answers N, with the extra elements in its rest. At a given length, a pattern without `..` of exactly that length contributes its elements; a pattern with `..` that fits contributes its prefix, a wildcard for each element its rest takes, and its suffix; an irrefutable pattern contributes wildcards. The rows then continue as a tuple of that many elements, so nested patterns such as `[Some(a), ..]` and `[None, ..]` are decided by their element type. A subject whose type is neither a closed sum nor a boolean now goes through the row check first, and only a domain the rows cannot enumerate, such as `Int`, needs an irrefutable arm.

Resolved Grill Log:
- **Q:** Why check lengths up to N rather than treat an array as an open domain? **A:** Sequence patterns name lengths, and lengths at or past N cannot be told apart by any arm, so finitely many lengths decide coverage exactly. _Rationale:_ `[]` with `[_, ..]` covers every array, and rejecting it forced a wildcard arm that hides a missing case. _Rejected:_ requiring `case _` for every array match.
- **Q:** Why is length N checked without the fixed patterns? **A:** None reaches it: N exceeds every fixed length, so only `..` patterns and irrefutable ones answer it, which is exactly how they answer every longer length. _Rejected:_ checking a separate open "longer" case, which would duplicate the specialization.

## Literal subjects (#1433)

`let age = 70` keeps its type open until something fixes it, so a match on `age` reached this module with no settled type and was accepted without a wildcard. The program then stopped with `E7011`. `checkUnsettled` now requires an irrefutable arm, since no set of literals or ranges covers a number.

Resolved Grill Log:
- **Q:** Why not settle the literal to `Int` before checking coverage? **A:** A later use may still fix it to another width, and coverage has the same answer for every number. _Rejected:_ settling the subject early, which refuses programs that pass the value to a sized parameter after the match.
- **Q:** Why stay silent when an arm names a structure? **A:** Such an arm settles the subject's type unless it is itself in error, and that error is already reported. _Rejected:_ a coverage report on top of an unknown constructor.
