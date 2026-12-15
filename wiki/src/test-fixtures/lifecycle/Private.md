---
type: module
path: "@root/test-fixtures/lifecycle/Private.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Private]
---

# Private

## Purpose and interface

Lifecycle fixture for annotations on a private function and on an implementation. The non-exported `hidden` carries `@since("0.1.4")`, the exported trait `Sized` is declared, and an implementation of it for `Int` is deprecated. `main` calls `hidden` and the implementation.

## Grill Log

- **Q:** Does a non-exported function accept a lifecycle annotation? **A:** The fixture applies one to `hidden` and calls it from `main`, so the annotation is exercised on a declaration that is not visible to importers.

## Referenced by

[[architecture/SEMANTICS]]
