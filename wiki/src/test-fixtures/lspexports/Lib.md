---
type: module
path: "@root/test-fixtures/lspexports/Lib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Exports Lib]
---

# LSP Exports Lib

## Purpose and interface

Language server fixture for exports. Module `Lib` exports `publicFn`, the sum `State` with variants `Ready` and `Loading`, and a foreign C block declaring `Handle`, `open`, and `close`. The function `privateFn` is declared without `export`.

## Grill Log

- **Q:** Is an unexported function visible to importers? **A:** No. `privateFn` is declared beside the exported `publicFn` without `export`, which the fixture uses to check that only exported names are offered.

## Referenced by

[[architecture/SEMANTICS]]
