---
type: module
path: "@root/test-fixtures/stdlib/UsesBitVector.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, collections, bits]
aliases: [Uses Bit Vector]
grammar: "[[grammar/pudu]]"
---

# Uses Bit Vector

## Purpose and interface

Executable fixture for `Std.BitVector`. It checks creation of all-zero and all-one vectors of 100 bits (the trailing word is masked, so the all-one count is 100), reading and writing bits across word boundaries (0, 63, 64, 99), out-of-bounds handling for get, set, and flip, the flip operation, word-parallel AND, OR, and XOR over 150 bits, bitwise NOT of a 70-bit vector, first-set and first-zero scans, and the round trip through bool lists together with a refusal for mismatched lengths.

## Grill Log

- **Q:** Why is a 100-bit all-ones vector expected to count exactly 100? **A:** The file comment on test 2 says trailing-word masking is checked. The final word of a 100-bit vector has bits beyond the length, and they must not be counted.

## Referenced by

[[00-INDEX]]
