---
type: module
path: "@root/test/Pudu/Frontend/StdTypesGapsSpec.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, frontend, template, std]
aliases: [Std Types Gaps Spec]
---

# Std Types Gaps Spec

## Purpose

Exercise six behaviors through compilation: a field comprehension replaces a
`T[K]` lookup that sits inside a conditional type, and the `Std.Types` gap
templates (`NonNullableFields`, `ReturnSome`, `AsyncReturnOk`,
`AsyncReturnErr`, and the widened facade) give the types their documentation
states.

## Interface

`stdTypesGapsProperties :: [(String, IO Property)]`

## Contract and coverage

- **field comprehension replaces T[K] inside a conditional** (refs #1160): a
  template whose field type is `T[K] extends Option[infer U] ? U : T[K]` gives
  the unwrapped type to a field whose `Option` is removed. Reading `name` as
  `Str` and writing `age` through `mut` check with no diagnostics. A field
  that is not an `Option` takes the else branch and keeps its type. A field
  that was unwrapped no longer accepts an `Option` value, reported as E3001.
- **Std.Types gap templates give their documented types** (refs #1161): every
  gap template checks clean in one program. `ReturnSome` on a function that
  returns `Option[Str]` gives `Str`, so a `Found` annotation of `Int` reports
  E3001. `AsyncReturnOk` and `AsyncReturnErr` give the `Ok` and `Err` types of
  an async `Result`. The same templates are also reached through the qualified
  `Std.Types.Record` and `Std.Types.Function` modules.
- **argument templates read each parameter whatever the arity** (refs #1166):
  `FirstArg`, `SecondArg`, and `ThirdArg` read the parameter at their position
  for zero-, one-, two-, and three-parameter functions, and a single tuple
  parameter stays whole. A position past the end of the parameter list gives
  `Never`.
- `RouteParams` names each parameter by the identifier after the colon:
  `:name.json` gives `name`, `:x:y` gives `x`, and a field outside the route
  is rejected (E3005). Refs #1169.
- **ReturnSome of a non-Option return** is checked through
  `FallbackIfNever[..., Bool]` rather than a bare `Never` annotation. Because a
  `Never` annotation currently accepts any value (refs #1162), a bare check
  would pass for any right-hand side. The fallback makes `ReturnSome` of a
  non-`Option` return resolve to `Bool`, so `true` checks and `1` reports
  E3001.
- Rejected alternative for the same case: a bare `Never` annotation, which
  accepts any value and so cannot fail.
- `CamelKeys` keeps leading and trailing underscores, and no field is renamed to start uppercase. Refs #1170.
- `only`/`without` on a sum report an unknown key as an unknown variant, and a dropped record or unit variant as absent (E3034). Refs #1171, #1172.

## Algorithm

The property compiles small programs whose prelude imports the gap templates
and declares a function for each shape under test. Each compilation collects
the diagnostic codes of its result, and the property compares those code lists
against the expected values. Each property wraps its assertions in `once`,
since every assertion is a single compilation with an exact expected list.

## Linkage

- **Requires:** [[Expand Template]], [[Compiler Pipeline]], the diagnostic code
  accessors, and the compile entry point `compileProgramSourceOver`.
- **Consumed by:** [[Repository Test Runner]] through `stdTypesGapsProperties`.

## Negative Logic

- No snapshot acceptance: the properties compare exact diagnostic code lists.
- No success claim from a program that failed to parse; the accepting program
  must produce an empty diagnostic list.
- The `Never` check is not a proof that `Never` is sound. It only pins the
  observable behavior of `FallbackIfNever` until #1162 is resolved.

## Grill Log

- **Q:** Why is `ReturnSome` of a non-`Option` return checked through
  `FallbackIfNever[NoneHere, Bool]` instead of a direct `Never` annotation? **A:**
  A `Never` annotation currently accepts any value, so `let _n: NoneHere = 1`
  would pass and the spec would certify a bug. Routing the `Never` result
  through `FallbackIfNever` gives it a concrete type, `Bool`, that the
  negative case can violate. The check is written so that it fails once #1162
  Refs #1162. _Rejected:_ asserting the bare `Never` form, which passes for
  every value and so proves nothing.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[Expand Template]]
