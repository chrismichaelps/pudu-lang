---
type: module
path: "@root/test-fixtures/lsphover/Helper.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lsp]
aliases: [LSP Hover Helper]
---

# LSP Hover Helper

## Purpose and interface

Language server fixture for hover documentation. Module `Helper` exports `helperOnly`, with the doc comment "Documentation belonging to Helper, not Root."

## Grill Log

- **Q:** Whose documentation does hover show for `helperOnly`? **A:** Helper's own. The comment is written to belong to this module so the hover answer can be told apart from Root's.

## Referenced by

[[architecture/SEMANTICS]]
