---
type: module
path: "@root/test-fixtures/lsphover/Root.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Hover Root]
---

# LSP Hover Root

## Purpose and interface

Language server fixture for hover documentation. `Root` imports `Helper` as `Helper` and exports `rootOnly`, which has its own doc comment, "Documentation belonging to Root."

## Grill Log

- **Q:** Does hover on `rootOnly` show documentation from `Helper`? **A:** No. Each module carries its own comment, and the fixture is built so a mix-up would show in the text.

## Referenced by

[[architecture/SEMANTICS]]
