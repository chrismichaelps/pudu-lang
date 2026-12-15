---
type: module
path: "@root/test-fixtures/stdlib/UsesBuffer.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, bytes, buffer]
aliases: [Uses Buffer]
grammar: "[[grammar/pudu]]"
---

# Uses Buffer

## Purpose and interface

Executable fixture for `Std.Buffer`. Helper functions test a 64-bit write and read round trip with unaligned offsets, scans for a value across a range with absent results for zero or negative counts, copies between buffers with bounds failures and a zero-length success, a byte conversion round trip with isolation, signed 64-bit, 64-bit float, and unsigned 32-bit reads and writes with out-of-range refusals, and fill and compare. `main` checks sizing, default zero reads, bounds refusals for reads and writes, and then the helpers. Writes return a new buffer, and the original is checked to be unchanged.

## Grill Log

- **Q:** Why does the round-trip helper read the original buffer after writing? **A:** The helper's final check reads offset 0 of the source after the writes, and it must still be zero. The result confirms that a write returns a new buffer rather than changing the value it was given.

## Referenced by

[[00-INDEX]]
