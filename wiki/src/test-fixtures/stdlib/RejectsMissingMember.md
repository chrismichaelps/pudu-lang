---
type: module
path: "@root/test-fixtures/stdlib/RejectsMissingMember.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, rejection, diagnostics]
aliases: [Rejects Missing Member]
grammar: "[[grammar/pudu]]"
---

# Rejects Missing Member

## Purpose and interface

Diagnostic fixture for a module member that is not an export. It imports `Std.Text` as `T` and calls `T.length(value)` in the function `wrong`. The file comment states that `length` is a built-in method on the value, not an export of `Std.Text`, and that the refusal must not name the alias as undefined.

## Grill Log

- **Q:** Why does the diagnostic for a missing module member point at a value method? **A:** The file comment records that the earlier message named the alias as an undefined name. `length` exists as a method on text values, so the refusal should say that the member is not an export rather than name the alias.

## Referenced by

[[00-INDEX]]
