---
type: module
path: "@root/test-fixtures/repl/Tiny.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, repl]
aliases: [REPL Tiny]
---

# REPL Tiny

## Purpose and interface

Small module loaded into a REPL session. It exports the function `twice`, which doubles an `Int`, and the constant `LIMIT` set to `10`. Its file comment records a load that changed the buffer's line count.

## Grill Log

- **Q:** Why is the module this small? **A:** Loading it must leave the buffer's line count unchanged, so that offsets after it stay valid and `:type` keeps its static answers.

## Referenced by

[[Testing]]
