---
type: module
path: "@root/test-fixtures/stdlib/UsesNumberParsing.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
tags: [fixture, stdlib, parsing]
aliases: [Uses Number Parsing]
---
# Uses Number Parsing

## Purpose

End-to-end interpreter and native parity fixture for `Str.toIntRadix`, `Std.Bool.parse`/`parseOr`,
`Std.Math.Float.parse`/`parseOr`, `Std.Text` strict/width-checked parsing helpers
(`wholeOf`, `countOf`, `parseInt`, `parseIntRadix`, `parseFloat`, `parseDecimal`, `parseBool`,
`parseInt8`..`parseUInt64`), and `Std.Text.Parse` (`float`, `decimal`, `radix`).

## Resolved Grill Log

- **Q:** Cover `INT64_MIN` and `UINT64_MAX` boundaries in both engines? **A:** Yes, along with
  out-of-range radices, invalid digits, and overflow cases.

## Referenced by

[[Std Text]] · [[Std Bool]] · [[Std Math Float]] · [[Eval Builtin TextNumber]] · [[Native Text Number]]
