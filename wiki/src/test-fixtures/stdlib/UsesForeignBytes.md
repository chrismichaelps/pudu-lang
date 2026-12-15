---
type: module
path: "@root/test-fixtures/stdlib/UsesForeignBytes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign interface]
aliases: [Uses Foreign Bytes]
---

# Uses Foreign Bytes

## Purpose and interface

Passes a run of bytes to a foreign library. The bytes are the program's own storage, lent for the length of the call and not copied, and the length travels beside them.

## Grill Log

- **Q:** Are the bytes copied at the boundary? **A:** No. The storage is lent for the call and only its length is passed beside it.

## Referenced by

[[00-INDEX]]
