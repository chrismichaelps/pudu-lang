---
type: module
path: "@root/test/Pudu/Type/Check/PrimitiveSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, primitives, literals]
aliases: [Type Check Primitive Spec]
---

# Type Check Primitive Spec

## Purpose and interface

Tests for primitive types, literals, bit widths, and text methods. The spec checks that:

- operators take their declared types: arithmetic on integers is `Int`, comparisons and boolean operators are `Bool`, text concatenation is `Str`, and mixed operands are E3001
- an integer literal takes the width of its context, every compiler-wired integer type accepts a fitting literal, and a suffix selects its exact type
- a literal outside its type's range is E3018, including signed and unsigned bounds, a negative unsigned literal, and a contextual literal that does not fit
- `BigInt` is unbounded, and a context-free literal too large for the default `Int` is E3018
- a floating literal defaults to `Float64`, a suffix selects `Float32` or `Float64`, and a `Float32` value that overflows is E3019, including in a pattern
- a `Float` annotation names `Float64`, and mixed float widths need an explicit conversion
- `Decimal` is an ordinary type whose literals are exact, and there is no implicit conversion between it and a float or an integer
- text methods have exact result types (`length` is `Int`, `charAt` is `Char`, `split` is `Array[Str]`), and an unknown method is E3005

Exports `primitiveProperties` and the named helpers used by other suites.

## Grill Log

- **Q:** Why does an unsuffixed float stay `Float64` even in a `Float32` context? **A:** Context does not narrow a literal's precision, since that would silently change its rounding. An explicit suffix is the only way to ask for `Float32`, so the author's choice is always visible in the source.
- **Q:** Why is an out-of-range literal an error rather than wrapped? **A:** A wrapped literal is a different value from the one written. Refusing it at the literal gives the author the mismatch at the point of writing.

## Referenced by

[[00-INDEX]]
