---
type: module
path: "@root/test-fixtures/lspexports/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Exports Main]
---

# LSP Exports Main

## Purpose and interface

Language server fixture for exports and aliases. `Main` imports `chosen` from `A.Wanted`, `Lib` as `L`, and `Z.Other` as `Z`. `main` reads `L.Ready` as a `L.State` and returns `chosen() + L.publicFn()`.

## Grill Log

- **Q:** Does the unqualified `chosen` come from `A.Wanted` or from `Z.Other`? **A:** From `A.Wanted`. The import list names it, and `Z.Other` is imported only under the alias `Z`.

## Referenced by

[[architecture/SEMANTICS]]
