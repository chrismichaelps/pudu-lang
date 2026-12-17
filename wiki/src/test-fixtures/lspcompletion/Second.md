---
type: module
path: "@root/test-fixtures/lspcompletion/Second.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Completion Second]
---

# LSP Completion Second

## Purpose and interface

Language server fixture for completion. Module `Second` exports the generic sum `Second[T]` with the variants `Shared(T)` and `OnlySecond`.

## Grill Log

- **Q:** Why do `First` and `Second` both declare a `Shared` variant? **A:** So a qualified name must resolve through the alias it is written with, and the same variant name in two modules does not make the answer ambiguous.

## Referenced by

[[architecture/SEMANTICS]]
