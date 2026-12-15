---
type: module
path: "@root/test-fixtures/lspoverlay/Lib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Overlay Lib]
---

# LSP Overlay Lib

## Purpose and interface

Language server fixture for editor overlays. Module `Lib` exports `before`, which returns 1. `Main` imports it as `L` and calls `L.before()`.

## Grill Log

- **Q:** Which module does `L.before` resolve to in `Main`? **A:** `Lib`. The alias `L` names this module, and `before` is its only export.

## Referenced by

[[architecture/SEMANTICS]]
