---
type: module
path: "@root/test-fixtures/stdlib/UsesHex.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, encoding]
aliases: [Uses Hex]
---

# Uses Hex

## Purpose and interface

Checks hexadecimal encoding and decoding: the empty input, lowercase and uppercase output, and decoding of both cases.

## Grill Log

- **Q:** Is the empty input a special case? **A:** Yes. The empty bytes encode to the empty text and decode to an empty array, and the checks cover that pair first.

## Referenced by

[[00-INDEX]]
