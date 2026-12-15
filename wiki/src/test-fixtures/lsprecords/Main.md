---
type: module
path: "@root/test-fixtures/lsprecords/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Records Main]
---

# LSP Records Main

## Purpose and interface

Language server fixture for record fields across modules. `Main` imports `Lib.Tools` as `T`, declares a local record `Point` with a single field `unrelated: Str`, and takes a `T.Point` parameter whose `x` field `main` returns.

## Grill Log

- **Q:** Does the local `Point` change which fields `p.x` offers? **A:** No. The parameter is typed `T.Point`, so its fields come from the imported record, and the local `Point` is a separate type.

## Referenced by

[[architecture/SEMANTICS]]
