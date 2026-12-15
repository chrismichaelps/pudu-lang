---
type: module
path: "@root/test-fixtures/stdlib/UsesDiff.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text]
aliases: [Uses Diff]
---

# Uses Diff

## Purpose and interface

Checks the line diff against identical texts, a pure insertion from empty text, a pure deletion to empty text and the unified diff output. Each check counts once in the total.

## Grill Log

- **Q:** What does an identical pair of texts produce? **A:** Only keep operations, and an empty unified diff, so no hunk is printed for text that did not change.

## Referenced by

[[00-INDEX]]
