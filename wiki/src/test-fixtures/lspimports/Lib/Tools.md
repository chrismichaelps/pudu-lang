---
type: module
path: "@root/test-fixtures/lspimports/Lib/Tools.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Imports Tools]
---

# LSP Imports Tools

## Purpose and interface

Language server fixture for import resolution. Module `Lib.Tools` exports `publicFn` and lives at `Lib/Tools.pudu`, so the dotted module name matches the nested path.

## Grill Log

- **Q:** How is a dotted module name resolved to a file? **A:** Through the nested folder. The file's location under `Lib/` matches the module name `Lib.Tools`.

## Referenced by

[[architecture/SEMANTICS]]
