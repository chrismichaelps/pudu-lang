---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Derive/Written.hs"
fidelity: Active
subsystem: "[[Semantics]]"
grammar: "[[grammar/haskell]]"
tags: [module, derive, expansion]
aliases: [Derive Written Value]
---

# Derive Written Value

## Purpose and interface

`writtenValue span field key` answers the expression a derive's `literal(key)` call becomes. It reads the single literal of the field's `key` attribute against the field's own type through [[Type Field Literal]]. A value the type settles is written into the generated code: a plain literal, a negated literal, or `Some` of either. A missing attribute, or a literal only the field's own reader can decide, is written as `None`.

## Invariants

Only a `Denotes` reading is written. `Undecided` and `Unfit` both answer `None`, so the field's reader decides at decode time. A checked program never reaches `Unfit` here, since the checker refuses it at the use with `E3105`. The attribute must be written once, with exactly one literal argument; otherwise the derive is refused at the call.

## Grill Log

- **Q:** Why write `None` for a literal the derive could read? **A:** Reading a quoted text or an exponent needs the field's reader, which owns that notation. The derive writes only what the literal states.
- **Q:** Why is the default a constant in generated code? **A:** A default written as a constant costs nothing when decoding. Parsing the text on every decode was the cost this replaces.

## References

Referenced by [[Derive Record Residualizer]] · [[Derive Residual Context]] · [[Type Field Literal]].

## Referenced by

[[Derive Record Residualizer]] · [[Derive Residual Context]] · [[Derive Member Names]] · [[Type Field Literal]] · [[Std Json]]
