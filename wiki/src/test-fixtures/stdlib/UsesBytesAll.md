---
type: module
path: "@root/test-fixtures/stdlib/UsesBytesAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, bytes, encoding]
aliases: [Uses Bytes All]
grammar: "[[grammar/pudu]]"
---

# Uses Bytes All

## Purpose and interface

Executable fixture for every export of `Std.Bytes`. The file header states that the two byte orders are checked against each other as well as against their own answers, and that a reader hands back the rest of its input. It checks making and unmaking, cutting (slice, take, drop, split at), putting together (concat, join, repeat, reverse), strided groups with their edge cases, searching, a reversible exclusive-or with a key, integer writes at every width and both orders with their exact byte arrays, one reader for each writer, byte runs and text read from the front, and hexadecimal and base64 encode and decode in both alphabets with a refusal for bad input.

## Grill Log

- **Q:** Why does a check write a number in one order and read it in the other? **A:** The file comment says a number written one way and read the other comes back reversed. Matching writer and reader only shows they agree with each other, so the cross-order check is what confirms the wire order.

## Referenced by

[[00-INDEX]]
