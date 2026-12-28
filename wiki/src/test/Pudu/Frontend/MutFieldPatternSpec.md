---
type: module
path: "@root/test/Pudu/Frontend/MutFieldPatternSpec.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, frontend, template]
aliases: [Mut Field Pattern Spec]
---

# Mut Field Pattern Spec

## Purpose

Exercise a `mut` field inside a conditional-type record pattern through
compilation: `infer` and `_` bind or accept a `mut` field's type, a record
pattern under a `mut` field must name every field, and an immutable field never
satisfies a `mut` requirement.

## Interface

```haskell
mutFieldPatternProperties :: [(String, IO Property)]
```

## Contract and coverage

- "a mut field in a record pattern matches infer and _ but stays invariant"
  compiles one program whose conditional types check with no diagnostics:
  - `{ mut name: infer N }` against a record with `mut name: Str` binds `N` to `Str`.
  - `{ mut name: _ }` matches the same record.
  - `{ mut score: Option[infer U] }` binds `U` to `Int` when `score` is `mut Option[Int]`.
  - `{ mut name: Str }` still matches when the field is `mut name: Str`.
- An immutable field never satisfies a `mut` requirement: `{ mut name: _ }`
  against a record whose `name` is not `mut` takes the false branch.
- A record pattern under a `mut` field that names fewer fields than the record
  does not match: `{ mut address: { city: Str } }` against an `address` record
  that also has `zip` takes the false branch.

Each case declares only the template it needs. A template whose answer names nothing is refused where it is
written, so a shared prelude with unused templates would fail before the case under test runs.

## Algorithm

The property compiles one small module whose prelude declares the records and
the conditional types under test. Each compilation collects the diagnostic codes
of its result, and the property compares those code lists against the expected
values. The accepting program must produce an empty diagnostic list.

## Linkage

- **Requires:** [[Expand Template]], [[Compiler Pipeline]], the diagnostic code accessors,
  and the compile entry point `runCompile`.
- **Consumed by:** [[Repository Test Runner]] through `mutFieldPatternProperties`.

## Negative Logic

- No snapshot acceptance: the property compares exact diagnostic code lists.
- No success claim from a module that failed to parse; the accepting program
  must produce an empty diagnostic list.

## Grill Log

- **Q:** Why must a record pattern under `mut` name every field? **A:** A `mut`
  field can be written through, so accepting a wider record would let a write
  store a value of the narrower shape. Refs #1163.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[Expand Template]]
