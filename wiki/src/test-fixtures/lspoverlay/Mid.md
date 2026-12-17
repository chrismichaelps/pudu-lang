---
type: module
path: "@root/test-fixtures/lspoverlay/Mid.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Overlay Mid]
---

# LSP Overlay Mid

## Purpose and interface

Language server fixture for editor overlays. `Mid` imports `Deep` as `D` and exports `relay`, which returns `D.deep()`. It is the middle module on the chain from `Chain` to `Deep`.

## Grill Log

- **Q:** Does `Mid` re-export anything from `Deep`? **A:** No. `relay` is its own function and calls `D.deep()` in its body.

## Referenced by

[[architecture/SEMANTICS]]
