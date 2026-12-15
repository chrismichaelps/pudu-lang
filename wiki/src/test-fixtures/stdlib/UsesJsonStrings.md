---
type: module
path: "@root/test-fixtures/stdlib/UsesJsonStrings.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, encoding]
aliases: [Uses Json Strings]
---

# Uses Json Strings

## Purpose and interface

Checks JSON string decoding: decoding to a value, rejection with a reason and position, and scalar text.

## Grill Log

- **Q:** Are bad strings rejected or repaired? **A:** Rejected, with the position of the fault.

## Referenced by

[[00-INDEX]]
