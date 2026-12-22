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

- Every expected type is asserted in both directions: the program reads the result at the expected type, and it reads the result at a different type that must be rejected. `Never` is accepted where any type is expected, so a one-way check would pass a condition that took the wrong branch.
- A `..infer R` rest at the start, the middle and the end of a tuple pattern binds exactly the elements the other patterns leave.
- A recursion that maps and reverses a tuple whose last element is itself a tuple reaches that inner tuple and produces the reversed list.
- An empty rest binds the empty tuple, and a tuple too short for the named patterns takes the other branch.
- A reference pattern `&(P)` matches a reference with the same `mut` and does not match a reference with the other `mut`.
- An `infer` name hides a template parameter of the same name in the chosen branch.
- `FieldOf` reads a field whose type is a record, and a second `FieldOf` reads a field of that record.
- Open parameters (#1269): `Option[T] extends Option[infer U]` is answered yes; `Option[T] extends Array[_]` is answered no; `T extends Int` inside `fn f[T]` is `E1078`.
- Undecided results are checked in each open position: a function, a type, a trait's `Self`, a comprehension filter (`when T[K] extends P`) and a `match` arm each report `E1078` for an open parameter that is not decided.
- `fn f[T extends _]` is built for each type, so the same condition is answered there and reports no diagnostic.

## Algorithm

The property compiles small modules, each declaring one template and one use of it. Each compilation collects the diagnostic codes of its result, and the property compares those codes against the expected list, empty when the program is well typed.

## Grill Log

- **Q:** Why assert every expected type in both directions? **A:** `Never` satisfies any expected type, so a condition that selected the wrong branch and produced `Never` would pass a one-way check. The reverse read must be rejected for the expected type to be proven.
