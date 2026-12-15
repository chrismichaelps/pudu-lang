---
type: module
path: "@root/test-fixtures/lspexports/Z/Other.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Exports Other]
---

# LSP Exports Other

## Purpose and interface

Language server fixture for exports. Module `Z.Other` exports `chosen`, which returns `Str`. It shares a name with the `Int`-returning `chosen` in `A.Wanted`.

## Grill Log

- **Q:** Why does this module export a name that another export already uses? **A:** So an unqualified import has to be resolved by the import list, and the same name from a second module must not be offered in its place.

## Referenced by

[[architecture/SEMANTICS]]
