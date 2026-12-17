---
type: module
path: "@root/test-fixtures/lspcompletion/First.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Completion First]
---

# LSP Completion First

## Purpose and interface

Language server fixture for completion. Module `First` exports the generic sum `First[T]` with the variants `Shared(T)` and `OnlyFirst`.

## Grill Log

- **Q:** Which variants should completion offer for `F.First` here? **A:** `Shared` and `OnlyFirst`. `OnlyFirst` exists only in this module, so it separates First's completions from Second's.

## Referenced by

[[architecture/SEMANTICS]]
