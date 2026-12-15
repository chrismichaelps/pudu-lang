---
type: module
path: "@root/test-fixtures/stdlib/UsesDbProtocolAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, database]
aliases: [Uses Db Protocol All]
---

# Uses Db Protocol All

## Purpose and interface

Checks every export of the protocol module against the wire bytes it stands for rather than against the reader beside it. Messages are built and their letter, stated length and payload are compared with the protocol layout, and the cut-short and bad-field refusals are checked on purpose. The column description layout is built byte by byte from the field widths.

## Grill Log

- **Q:** Why is the stated length checked on every message? **A:** The length is the only field a reader has to go on. One byte short leaves a byte the next read takes for a letter, and one byte long waits for bytes that never arrive, so both look like a hang rather than a malformed message.

## Referenced by

[[00-INDEX]]
