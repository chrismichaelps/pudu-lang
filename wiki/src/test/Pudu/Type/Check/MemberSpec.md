---
type: module
path: "@root/test/Pudu/Type/Check/MemberSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, members, deferred]
aliases: [Type Check Member Spec]
---

# Type Check Member Spec

## Purpose and interface

Type checker tests for reads whose receiver type is not yet known when the read is made, and for
the `join` method on collections. The properties check that:

- `testGivenInputs`: a function literal passed as an argument takes its parameter types from the
  callee's input types when its body reads them ([[Type Check Hint]]). This includes an accumulator
  whose type is fixed by a later argument of the same call, and function literals nested inside
  other function literals. A wrong annotation on the result is refused with `E3001`.
- `testSettledMembers`: a member read before its receiver is known is typed once the receiver
  settles. This holds for built-in methods, record fields and trait methods. A member of a queued
  member is accepted, and so is a receiver settled by an integer literal. An integer literal used by
  a queued read keeps its type until that read settles, and a wide integer literal read this way is
  accepted. A queued call is checked with the unsafe regions that were open where it was written.
  Types settled by a later declaration are accepted, including a constant, a function result and a
  parameter type written by a later declaration. Reads through an index, a slice, a loop and a
  tuple position of an open value are accepted. A dynamic result of a reducer is accepted.
- `testRefusedMembers`: a wrong use of such a member is reported. A result type that disagrees is
  `E3001`, a missing member is `E3005`, and disagreeing arguments are `E3003`. A receiver that never
  settles is the warning `W3008` at the end of the module. `W3008` is not reported after another
  error in the module, since that error is usually why the type is open. A function literal nothing
  calls is also `W3008`. A called method that changes an unwritten
  parameter is `E3078`, and a captured name is `E3076`; a local `var` is accepted. Reading such a
  method without calling it is `E3122`. The cases also cover an exclusive reference to a generic parameter.
- `testJoinedElements`: `join` on a collection whose elements are not `Str` or `dynamic` is `E3121`.
  This covers `Int` literals, a type parameter, and an empty `Array[Int]`. A `dynamic` element is
  accepted, since it may hold text known only at run time. A separator that is not text is `E3001`.
  `join` on `Str` elements, on `dynamic` elements, on borrowed text, and on elements rendered to text
  is accepted.

Each case is a complete program run through the checker. A refusal asserts the exact list of
diagnostic codes. An acceptance asserts an empty list, and where the case has a result type it
asserts that type too.

Exports `memberProperties` only. The property is registered in [[Type Test Coordinator]].

## Grill Log

- **Q:** Why assert both the diagnostic code and the recorded type? **A:** An accepted program with a wrong type is the failure these rules exist to prevent. A diagnostic check alone would pass a program that is accepted with the wrong type. The recorded type is therefore asserted on every case that has one, and the code is asserted on every refusal.

## Related

- [[Type Check Deferred]] holds the rule for reads made before their receiver settles.
- [[Type Check Argument]] holds the rule for argument order and the hints given to function literal parameters.
- [[Type Check Hint]] holds the rule for when a hint is taken.
- [[Type Check Rule]] holds the rule shared by the checks above.

## Referenced by

[[src/test/_MOC]] · [[Type Check Deferred]] · [[Type Check Argument]] · [[Type Check Hint]]
