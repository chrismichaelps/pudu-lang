---
type: module
path: "@root/test-fixtures/stdlib/RejectsUnknownMember.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, rejection, diagnostics]
aliases: [Rejects Unknown Member]
grammar: "[[grammar/pudu]]"
---

# Rejects Unknown Member

## Purpose and interface

Diagnostic fixture for a member that a module does not export. It imports `Std.Map` as `M` and calls `M.of([("a", 1)])` in the function `wrong`. The file comment states that `of` is neither a prelude binding nor a built-in method, so the only honest advice is to look at what the module exports.

## Grill Log

- **Q:** Why does the diagnostic point at the module exports and not at a similar name? **A:** The file comment says `of` matches neither a prelude binding nor a built-in method, so the only accurate suggestion is to consult the module export list.

## Referenced by

[[00-INDEX]]
