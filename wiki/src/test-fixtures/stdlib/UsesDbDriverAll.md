---
type: module
path: "@root/test-fixtures/stdlib/UsesDbDriverAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, database]
aliases: [Uses Db Driver All]
---

# Uses Db Driver All

## Purpose and interface

Exercises every export of the driver layer with a fake driver that writes down each call it receives: which URI was opened, which statement ran, how many values were passed, and the order of transaction begin, commit and rollback. A driver is an ordinary value, so the calls can be checked without a connection.

## Grill Log

- **Q:** Why is the driver a recording value rather than a real engine? **A:** A driver is an ordinary record of functions, so a caller's calls can be asserted directly, including which connection a call arrived on.

## Referenced by

[[00-INDEX]]
