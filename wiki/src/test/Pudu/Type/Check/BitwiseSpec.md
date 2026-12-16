---
type: module
path: "@root/test/Pudu/Type/Check/BitwiseSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, operators, bitwise]
aliases: [Type Check Bitwise Spec]
---

# Type Check Bitwise Spec

## Purpose and interface

Type checker tests for `|`, `&` and `^`. The property checks that:

- each of `|`, `&`, `^` is admitted when both operands are one integer type (twelve cases: four widths, `Int`, `UInt8`, `Int64` and `BigInt`, times three operators). These widths are a sample of the integer family, not all of it; the family also has the other signed and unsigned widths.
- `Bool` operands are refused with `E3119` for all three operators, each with the logical-spelling hint (3 cases)
- every operator `|`, `&`, `^` over `Str`, `Float64`, `Float32`, `Char`, `(Int, Int)` and `()` is refused with `E3119` (18 cases, in addition to the 3 `Bool` cases)
- operands of two different integer types are the unification diagnostic `E3001`, not a second `E3119`
- a generic operand `T` is left to its use and is not refused at its definition
- `small & 10`, with `small: UInt8`, has type `UInt8`, so the integer literal takes the width of its partner

Exports `bitwiseProperties` and `testBitwiseOperands`. The property is registered in [[Type Test Coordinator]].

## Grill Log

- **Q:** Why does the property test every width against every operator instead of a few representative cases? **A:** The backends implement the operators per width, so a width-specific regression would pass a single `Int` case. The cross product is small and each case is a complete program through the checker.
- **Q:** Why is a `Bool` case required when the refusal is already tested for text and tuples? **A:** `Bool` was the one non-integer the checker admitted before this change, so it is the regression that matters most. It is checked for all three operators because each has its own logical spelling in the hint.

## Referenced by

[[src/test/_MOC]] · [[Type Check Bitwise]] · [[Type Test Coordinator]]
