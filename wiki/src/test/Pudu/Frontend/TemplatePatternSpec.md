---
type: module
path: "@root/test/Pudu/Frontend/TemplatePatternSpec.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, frontend, template]
aliases: [Template Pattern Spec]
---

# Template Pattern Spec

## Purpose

Exercise tuple rests, reference patterns, hidden parameters and nested lookups in template conditions through compilation, asserting the type each condition produces.

## Interface

```haskell
templatePatternProperties :: [(String, IO Property)]
```

## Contract and coverage

- Every expected type is asserted in both directions: the computed type and the expected type are each accepted where the other is expected. `Never` is accepted where any type is expected, so a one-way check would pass a condition that took the wrong branch.
- A rest of one element is compared as that element in conditions, bounds, record, function and repeated `infer` patterns, and in `match` arms.
- Two `.._` in one tuple pattern are `E1077`, as two `..infer` are.
- A `..infer R` rest at the start, the middle and the end of a tuple pattern binds exactly the elements the other patterns leave.
- A recursion that maps and reverses a tuple whose last element is itself a tuple reaches that inner tuple and produces the reversed list.
- An empty rest binds the empty tuple, and a tuple too short for the named patterns takes the other branch.
- A reference pattern `&(P)` matches a reference with the same `mut` and does not match a reference with the other `mut`.
- An `infer` name hides a template parameter of the same name in the chosen branch.
- `FieldOf` reads a field whose type is a record, and a second `FieldOf` reads a field of that record.
- Open parameters (#1269): `Option[T] extends Option[infer U]` is answered yes; `Option[T] extends Array[_]` is answered no; `T extends Int` inside `fn f[T]` is `E1078`.
- Undecided results are checked in each open position: a function, a type, a trait's `Self`, a comprehension filter (`when T[K] extends P`) and a `match` arm each report `E1078` for an open parameter that is not decided.
- `Self` in an implementation names the target type: a template condition on `Self` for `impl Tell for Point` is answered with no diagnostic, and so is one nested inside a type (`Inner[Option[Self]]`) for `impl Tell for Int`.
- In an implementation for `Box[T]`, a condition on `Self` whose target holds the implementation's own parameter `T` is undecided and reports `E1078`.
- `fn f[T extends _]` is built for each type, so the same condition is answered there and reports no diagnostic.
- Property "a match arm names what it matched": `Option(U)`, `Array(U)`, `Record(R)`, `Sum(S)`, `Fn(P, R)` and `AsyncFn(P, R)` arms each bind the stated type, and a plain name binds any type.
- Property "a match no arm takes is reported, and an arm's name is a type's": a type no arm takes reports `E1079`, a lowercase arm name reports `E1011`, and an arm's name hides a template parameter of the same name in that arm only.

## Algorithm

The property compiles small modules, each declaring one template and one use of it. Each compilation collects the diagnostic codes of its result, and the property compares those codes against the expected list, empty when the program is well typed.

## Grill Log

- **Q:** Why assert every expected type in both directions? **A:** `Never` is accepted where any type is expected, so one direction alone would pass when the wrong branch gives `Never`. Each of the two types must be accepted where the other is expected, which proves they are the same type.
