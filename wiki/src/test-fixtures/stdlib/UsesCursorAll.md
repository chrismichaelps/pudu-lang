---
type: module
path: "@root/test-fixtures/stdlib/UsesCursorAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, bytes, cursor]
aliases: [Uses Cursor All]
grammar: "[[grammar/pudu]]"
---

# Uses Cursor All

## Purpose and interface

Executable fixture for every export of `Std.Bytes.Cursor`. The file header states that each read is checked for both halves of its answer, the value and the cursor that follows, so that a reader which answers the right number without moving would fail. The fixture reads from a nine-byte source. It checks the starting position and remaining count, peeking without moving, seeking and skipping (including refusals past the end), taking a run of bytes, reading one byte, reading 16, 32, and 64-bit values in both orders with the position moved by each width, the two orders reading the same bytes as different numbers, and that each width refuses when too few bytes remain.

## Grill Log

- **Q:** Why does each read check the position as well as the value? **A:** The file header says a reader that answers the right number without moving on would pass a value-only check, and the next read would then return the same bytes again. Checking the position after each read rules that out.

## Referenced by

[[00-INDEX]]
