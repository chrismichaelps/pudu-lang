---
type: module
path: "@root/test-fixtures/stdlib/UsesWidths.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, integer-width, overflow]
aliases: [Uses Widths]
---

# Uses Widths

## Purpose and interface

Fixture for declared integer widths. It defines three `Int8` functions: `addNarrow` with checked `+`,
`wrapNarrow` with wrapping `&+`, and `clampNarrow` with saturating `+|`. Its exported `main` returns a
total of weighted checks.

The checks cover an in-range sum through a parameter typed `Int8`, a literal bound by an annotated `let`,
and a literal with an `i8` suffix, each reaching 120. Wrapping `127 &+ 1` gives `-128`, and saturating
`127 +| 100` gives `127`. A plain `Int` multiplication of 2000000 by 2 is left unaffected by the width
rules.

The comment in the source also says that a literal such as 128 is refused for `Int8`. The fixture itself
does not contain such a literal, so that refusal is not exercised here.

## Grill Log

- **Q:** Why is a plain literal treated as `Int8` when a parameter or annotation requires it? **A:** The
  checker decides the literal's width from its context, so the value is built as the declared type and
  the arithmetic is computed against that width.
- **Q:** Why check wrapping and saturating forms together with checked addition? **A:** The three operators
  differ only at the width boundary, so the fixture reaches the boundary with each one.

## Referenced by

[[Runtime Evaluation Spec]] · Std Int
