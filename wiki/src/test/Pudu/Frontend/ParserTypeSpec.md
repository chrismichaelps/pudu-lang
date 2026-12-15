---
type: module
path: "@root/test/Pudu/Frontend/ParserTypeSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, type]
aliases: [Parser Type Spec]
---

# Parser Type Spec

## Purpose and interface

Tests for the type-expression parser on its own. The spec checks that:

- a mutable reference to a qualified generic path keeps the reference, the path, and its argument
- `()` is the unit type, `(Int)` is a grouped named type, and `(Int, Str,)` is a two-member tuple, with no diagnostics
- an empty argument list `Box[]` is invalid and reported with E1020
- several hundred nested reference markers are reported with E1099 once

Exports `parserTypeProperties`.

## Grill Log

- **Q:** Why is `(Int)` a grouped type and not a one-member tuple? **A:** A one-member tuple needs a
  trailing comma, as in value syntax, so the parenthesised form without a comma is only grouping.
- **Q:** Why is an empty argument list an error rather than a zero-argument generic? **A:** A bracket
  promises arguments, and an empty one usually means the author left a type out. Refusing it points at the
  missing type instead of building a generic that takes nothing.

## Referenced by

[[00-INDEX]]
