---
type: module
path: "@root/test-fixtures/qualified/RejectsUndeclaredType.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, qualified]
aliases: [Qualified Rejects Undeclared Type]
---

# Qualified Rejects Undeclared Type

## Purpose and interface

Refusal fixture. Imports `Std.Map` as `Mp` and uses `Mp.Nowhere` as a return type, a name that the module does not declare.

## Grill Log

- **Q:** What does this fixture isolate? **A:** A qualified type name with no declaration behind it, with no other error in the file.

## Referenced by

[[Testing]]
