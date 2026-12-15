---
type: module
path: "@root/test-fixtures/lspmethods/Other.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Methods Other]
---

# LSP Methods Other

## Purpose and interface

Language server fixture for method resolution. Module `Other` exports a record `Box`, an exported trait `Wrong` with a default `wrongMethod`, and an empty implementation of `Wrong` for `Box`.

## Grill Log

- **Q:** Is the implementation of `Wrong` for `Box` declared with the trait or with the type? **A:** Here it is declared in the same module as both, so a method on `O.Box` resolves through this module.

## Referenced by

[[architecture/SEMANTICS]]
