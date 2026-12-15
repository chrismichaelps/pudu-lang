---
type: module
path: "@root/test-fixtures/lspoverlay/Deep.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Overlay Deep]
---

# LSP Overlay Deep

## Purpose and interface

Language server fixture for editor overlays. Module `Deep` exports `deep`, which returns 1. It is the last module on the chain from `Chain` through `Mid`.

## Grill Log

- **Q:** What role does `Deep` play in the overlay chain? **A:** It is the module at the end of the chain, the one whose contents an overlay can change for every importer above it.

## Referenced by

[[architecture/SEMANTICS]]
