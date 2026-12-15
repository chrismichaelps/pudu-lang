---
type: module
path: "@root/test-fixtures/stdlib/UsesBitsAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, bits]
aliases: [Uses Bits All]
grammar: "[[grammar/pudu]]"
---

# Uses Bits All

## Purpose and interface

Executable fixture for every export of `Std.Bits`. The file header states the checks use an unsigned 32-bit value, because the answers depend on the width. It covers the pairwise operations, complement, shifts and rotations, the width, single-bit reads, sets, clears, and flips, the population count through a generic `setBits` function bounded by the `Bits` trait, leading and trailing zero counts, lowest and highest set bit (absent for zero), single-bit detection, bit lists, binary and hexadecimal text, the zero and ones values, masks and extraction, and the next power of two.

## Grill Log

- **Q:** Why is the fixture fixed to one width? **A:** The file header says a function that read the width from the wrong place would answer for 64 bits and be wrong here by exactly the difference. A single width makes that difference visible.

## Referenced by

[[00-INDEX]]
