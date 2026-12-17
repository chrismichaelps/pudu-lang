---
type: module
path: "@root/test-fixtures/capturedependency/Lib/Maker.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, closure, capture]
aliases: [Capture Dependency Maker]
---

# Capture Dependency Maker

## Purpose and interface

Defines `make(kept: Int) -> fn(Int) -> Int`. It builds an array of 500 integers that it never uses, then returns a
closure that adds `kept` to its argument. The closure must capture `kept` and must not retain the unused array.

## Grill Log

- **Q:** Why build a large array that is never read? **A:** It is the value a closure must not keep alive. The
  program-level regression inspects what the closure captured, because a closure that over-retains and one that
  retains exactly what it needs return the same number.

## Referenced by

capturedependency/Main
