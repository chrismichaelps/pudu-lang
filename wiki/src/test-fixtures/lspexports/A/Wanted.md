---
type: module
path: "@root/test-fixtures/lspexports/A/Wanted.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Exports Wanted]
---

# LSP Exports Wanted

## Purpose and interface

Language server fixture for exports. Module `A.Wanted` exports `chosen`, which returns `Int`. `Main` imports it by name.

## Grill Log

- **Q:** Which `chosen` does `Main` import? **A:** The one named in its import list, `import A.Wanted {chosen}`, which is this module's export.

## Referenced by

[[architecture/SEMANTICS]]
