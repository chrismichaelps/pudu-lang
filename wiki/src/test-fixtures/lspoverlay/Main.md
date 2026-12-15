---
type: module
path: "@root/test-fixtures/lspoverlay/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Overlay Main]
---

# LSP Overlay Main

## Purpose and interface

Language server fixture for editor overlays. `Main` imports `Lib` as `L` and `main` returns `L.before()`.

## Grill Log

- **Q:** Which export does `main` use? **A:** `before` from `Lib`, reached through the alias `L`.

## Referenced by

[[architecture/SEMANTICS]]
