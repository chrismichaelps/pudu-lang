---
type: module
path: "@root/test-fixtures/stdlib/UsesBitSet.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections, bits]
aliases: [Uses Bit Set]
grammar: "[[grammar/pudu]]"
---

# Uses Bit Set

## Purpose and interface

Executable fixture for `Std.BitSet`. It checks an empty set, a singleton, and a set built from the values 0, 1, 63, 64, 127, 1000, and 5000, which span several blocks. It covers membership at and between those values, removal, `fromBlocks` with a valid map and one with a block value out of range, the set operations union, intersection, difference, and symmetric difference over two small sets, and the subset and disjoint predicates. Each passing check adds one to the total.

## Grill Log

- **Q:** Why are values such as 63, 64, and 127 included? **A:** The comment on the multi-block case says these values cross the boundary between words, so a bug at the block edge changes the membership answer for them.

## Referenced by

[[00-INDEX]]
