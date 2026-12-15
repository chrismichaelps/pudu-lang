---
type: module
path: "@root/test-fixtures/importchain/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports]
aliases: [Importchain Main]
grammar: "[[grammar/pudu]]"
---

# Importchain Main

## Purpose and interface

Entry module of the import chain fixture. It imports [[Chain Top]] as `Top` and its `main` returns
`Top.doubled()`, which is `42` when every link in the chain resolves.

## Grill Log

- **Q:** Why does `main` return the value instead of printing it? **A:** The exit status carries the
  result, so the test checks the answer without parsing output.

## Referenced by

[[Chain Top]] · [[Testing]]
