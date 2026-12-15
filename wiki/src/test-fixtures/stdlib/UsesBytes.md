---
type: module
path: "@root/test-fixtures/stdlib/UsesBytes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, bytes, encoding]
aliases: [Uses Bytes]
grammar: "[[grammar/pudu]]"
---

# Uses Bytes

## Purpose and interface

Executable fixture for `Std.Bytes` in its core functions. The file header states that each check answers 1 when it holds and that checks are made against published vectors where a format has them. It covers text and byte length (a pound sign encodes to two bytes), hexadecimal encoding, slicing and bounds, searching, base64 vectors from the format specification in both directions, the URL alphabet, decoding errors for bad length and bad digits with their positions, large round trips through hex and both base64 alphabets, integer writes and reads, splitting, joining, and repetition.

## Grill Log

- **Q:** Why is a length of the pound sign checked as two? **A:** The file comment says a length is counted in bytes rather than characters. The two-byte result is that count, and it is what makes the text-to-bytes conversion distinct from character counting.

## Referenced by

[[00-INDEX]]
