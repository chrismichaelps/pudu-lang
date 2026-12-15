---
type: module
path: "@root/test-fixtures/lspworkspace/one/src/Lib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Workspace One Lib]
---

# LSP Workspace One Lib

## Purpose and interface

Language server fixture for workspace roots. Module `Lib` under `one/src` exports `fromOne`, which returns 1.

## Grill Log

- **Q:** Why are there two modules named `Lib`? **A:** They sit under separate workspace roots, `one/src` and `two/src`, so each root resolves its own `Lib` and exports a different function.

## Referenced by

[[architecture/SEMANTICS]]
