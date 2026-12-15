---
type: module
path: "@root/test-fixtures/lspworkspace/two/src/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Workspace Two Main]
---

# LSP Workspace Two Main

## Purpose and interface

Language server fixture for workspace roots. `Main` under `two/src` imports `Lib` as `L` and returns `L.fromTwo()`.

## Grill Log

- **Q:** Which `Lib` does this `Main` import? **A:** The one in the same root, `two/src/Lib`, which exports `fromTwo`.

## Referenced by

[[architecture/SEMANTICS]]
