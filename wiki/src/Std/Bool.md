---
type: module
path: "@root/lib/Std/Bool.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, bool]
aliases: [Std Bool]
---
# Std Bool

## Purpose

Total boolean combinators, conversions, strict parsing, and array predicates.

## Interface

- `not`, `and`, `or`, `xor`, `implies`, `select`
- `toInt(value: Bool) -> Int`, `toText(value: Bool) -> Str`
- `parse(text: Str) -> Option[Bool]` — strict `"true"` / `"false"` reader.
- `parseOr(text: Str, fallback: Bool) -> Bool` — strict parse with caller-supplied fallback.
- `all(values: &Array[Bool]) -> Bool`, `any(values: &Array[Bool]) -> Bool`

## Grill Log

- **Q:** Should `Bool.parse` accept `"TRUE"`, `"1"`, `"yes"`, or surrounding spaces? **A:** No.
  _Rationale:_ strict exact spelling (`"true"` / `"false"`) matches `Bool.toText` and `Str.toInt` /
  `Str.toFloat` / `Decimal.parse`, avoiding ambiguous coercion on untrusted input.

## Referenced by

[[src/Std/_MOC]] · [[architecture/STDLIB]]
