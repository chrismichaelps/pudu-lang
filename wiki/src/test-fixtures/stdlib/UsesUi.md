---
type: module
path: "@root/test-fixtures/stdlib/UsesUi.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Ui]
---

# Uses Ui

## Purpose and interface

A counter: the smallest screen that has state, a view, and an event.

Imports:

- `import Std.Html as Html`
- `import Std.Option as Option`
- `import Std.Ui {AtTheServer, Locally, Reattributed, Replaced, Retexted}`
- `import Std.Ui as Ui`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A component renders from its state, and renders the same twice.

## Referenced by

[[Std Html]] · [[Std Option]] · [[Std Ui]]
