---
type: module
path: "@root/test-fixtures/lspcompletion/Root.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Completion Root]
---

# LSP Completion Root

## Purpose and interface

Language server fixture for completion through import aliases. `Root` imports `First` as `F` and `Second` as `S`, takes a `F.First[Int]` parameter, and matches `F.Shared` and `F.OnlyFirst`. The alias `S` is imported but not used in the body.

## Grill Log

- **Q:** Why is `Second` imported without use in `main`? **A:** The import is there so completion can offer `S` as an alias while the body refers only to `F`.

## Referenced by

[[architecture/SEMANTICS]]
