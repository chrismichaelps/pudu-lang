---
type: module
path: "@root/test-fixtures/capturedependency/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, closure, capture]
aliases: [Capture Dependency Main]
---

# Capture Dependency Main

## Purpose and interface

Entry for the capture dependency fixture. `main` returns the closure built by `Lib.Maker.make(40)`. Evaluating
the closure on 2 gives 42. The fixture's assertion concerns what the closure holds, which the program result alone
does not show.

## Grill Log

- **Q:** Why return the closure rather than call it? **A:** The check is on the captured environment, so the
  closure must escape its maker and be inspected there.

## Referenced by

capturedependency/Lib/Maker
