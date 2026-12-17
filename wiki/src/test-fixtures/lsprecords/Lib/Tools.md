---
type: module
path: "@root/test-fixtures/lsprecords/Lib/Tools.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Records Tools]
---

# LSP Records Tools

## Purpose and interface

Language server fixture for record fields. Module `Lib.Tools` exports the record `Point` with the fields `x: Int` and `label: Str`.

## Grill Log

- **Q:** Which fields does the exported `Point` offer? **A:** `x` and `label`. The record is the one `Main` reads through the alias `T`.

## Referenced by

[[architecture/SEMANTICS]]
