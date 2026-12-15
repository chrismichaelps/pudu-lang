---
type: module
path: "@root/test-fixtures/stdlib/RejectsEmptyForeignSymbol.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, rejection]
aliases: [Rejects Empty Foreign Symbol]
grammar: "[[grammar/pudu]]"
---

# Rejects Empty Foreign Symbol

## Purpose and interface

Refusal fixture for a foreign declaration whose symbol name is the empty string. The function `absolute` is declared with `symbol ""` over an `Int32` argument, and `main` calls it inside `unsafe(foreign)`. An empty name cannot name a native entry point, so the declaration is refused.

## Grill Log

- **Q:** What does the empty name refer to? **A:** Nothing: the symbol field is empty, so the declaration names no native entry point and is refused before any call.

## Referenced by

[[00-INDEX]]
