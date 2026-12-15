---
type: module
path: "@root/test-fixtures/lspworkspace/two/src/Lib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Workspace Two Lib]
---

# LSP Workspace Two Lib

## Purpose and interface

Language server fixture for workspace roots. Module `Lib` under `two/src` exports `fromTwo`, which returns 2.

## Grill Log

- **Q:** How does this `Lib` differ from the one under `one/src`? **A:** Its export is `fromTwo`, and it is reached only from the `Main` in `two/src`.

## Referenced by

[[architecture/SEMANTICS]]
