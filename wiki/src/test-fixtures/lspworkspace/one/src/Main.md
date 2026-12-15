---
type: module
path: "@root/test-fixtures/lspworkspace/one/src/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Workspace One Main]
---

# LSP Workspace One Main

## Purpose and interface

Language server fixture for workspace roots. `Main` under `one/src` imports `Lib` as `L` and returns `L.fromOne()`.

## Grill Log

- **Q:** Which `Lib` does this `Main` import? **A:** The one in the same root, `one/src/Lib`, which exports `fromOne`.

## Referenced by

[[architecture/SEMANTICS]]
