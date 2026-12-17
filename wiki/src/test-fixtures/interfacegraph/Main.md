---
type: module
path: "@root/test-fixtures/interfacegraph/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, imports]
aliases: [Interface Graph Main]
grammar: "[[grammar/pudu]]"
---

# Interface Graph Main

## Purpose and interface

Entry module of the interface graph fixture. It imports [[Interface Graph Left]], [[Interface Graph Lib]]
and [[Interface Graph Right]], and `main` returns `Left.left() + Right.right() + Lib.make()`, which is
`4`.

## Grill Log

- **Q:** Why import `Lib` directly as well as through its importers? **A:** The entry module reaches the
  same declaration both directly and transitively, so the total checks that it is counted once per call.

## Referenced by

[[Testing]]
