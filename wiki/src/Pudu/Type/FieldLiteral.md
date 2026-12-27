---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Type/FieldLiteral.hs"
fidelity: Active
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, type, attributes]
aliases: [Type Field Literal]
---

# Type Field Literal

## Purpose and interface

`readFieldLiteral field literal` decides what an attribute literal gives a field of type `field`. It answers one of three readings:

| Reading | Meaning |
|---|---|
| `Denotes value` | The literal is the field's value. `value` is a `Plain` literal, a `Negative` literal, `Present` of either, or `Absent`. |
| `Undecided` | Only the field's own reader can tell, for example a quoted text for `Str`, an exponent, or any type this module does not know. |
| `Unfit` | No reader gives the field this value. |

Readings by field type:

| Field type | Denotes | Undecided | Unfit |
|---|---|---|---|
| `Option[T]` | `null` or `"null"` as `Absent`; otherwise the reading of `T`, wrapped as `Present` | as `T` | as `T` |
| `Str` | any literal except a quoted text | a quoted text | any other literal |
| `Bool` | `true` or `false`, or their texts | none | other literals |
| `Char` | a character literal | a text | other literals |
| `Float64`, `Float32` | a float literal, or an integer without suffix | a number text with an exponent | other literals |
| `Decimal` | a decimal literal | an integer, a float, or a number text | other literals |
| integer types | an integer within the type's range, or its whole-number text | an exponent text | a fraction, an out-of-range value, a suffix of another type |
| `Array[T]`, `Set[T]`, `Map[K, V]` | none | a text | other literals |

Other field types answer `Undecided`.

## Invariants

The checker and derive expansion both call this one function, so they never disagree: a literal the checker accepts is the literal the derive writes, and a literal the checker refuses is never written. Range is read against the target pointer width. Negative values are written as a unary minus over the magnitude.

## Grill Log

- **Q:** Why one reading for both the checker and the derive? **A:** Two readings would let a literal pass the use and then be written as `None`, or be refused at the use yet written anyway.
- **Q:** Why is a quoted text `Undecided` for `Str`? **A:** A text written with quotes inside it is also a text in another notation, such as JSON, so the field's reader decides what it means.

## References

Referenced by [[Type Check Attribute]] · [[Derive Written Value]] · [[Derive Residual Context]].

## Referenced by

[[Type Check Attribute]] · [[Derive Written Value]] · [[Std Json]] · [[Std Meta]]
