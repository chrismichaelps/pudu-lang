---
type: module
path: "@root/test-fixtures/lspoverlay/Chain.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Overlay Chain]
---

# LSP Overlay Chain

## Purpose and interface

Language server fixture for editor overlays across imports. `Chain` imports `Mid` as `M` and `main` returns `M.relay()`. The call reaches `Deep` through `Mid`.

## Grill Log

- **Q:** How far does an overlay on a dependency have to travel? **A:** Through each import on the path. An edit to `Deep` reaches `main` only by way of `Mid`, and the fixture is the chain that test follows.

## Referenced by

[[architecture/SEMANTICS]]
