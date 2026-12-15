---
type: module
path: "@root/test/Pudu/Eval/Foreign/ResultSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, foreign, evaluation]
aliases: [Foreign Result Spec]
---

# Foreign Result Spec

## Purpose and interface

Property tests for converting a value returned by a foreign library into the shape its declaration
names. The spec checks that:

- a carrier of the wrong category (integer, float, boolean, text, record) is refused
- a record must have every declared field, with the declared names, in the declared order, and each
  field of the declared category
- a field cannot hold a handle, a byte run, or nothing
- nested records convert at every depth
- an absent text value is reported under the name of the field that declared it
- an unsigned 64-bit result keeps the bit pattern the library sent, and a signed one keeps its sign
- an integer outside its declared width is refused, at both edges

Exports `resultProperties`.

## Grill Log

- **Q:** Why is a record shorter than its declaration a mismatch rather than a smaller record?
  **A:** The declaration says what the record should contain. A missing or renamed field is a boundary
  fault, so the conversion reports it rather than building a value of a different shape.
- **Q:** Why is an unsigned 64-bit result read through a reinterpreting conversion? **A:** The boundary
  carries every integer in a signed slot, so the top bit arrives negative and is read back as an
  unsigned value.

## Referenced by

[[00-INDEX]]
