---
type: module
path: "@root/test-fixtures/stdlib/UsesIoAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, files]
aliases: [Uses Io All]
---

# Uses Io All

## Purpose and interface

Checks every export of the input-output module that touches a file, by writing and reading the file back. Path functions are checked against the separator the module reports, not a written slash.

## Grill Log

- **Q:** Why check the path separator from the module? **A:** So the checks read the same on a machine that separates paths differently.

## Referenced by

[[00-INDEX]]
