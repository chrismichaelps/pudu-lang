---
type: module
path: "@root/test-fixtures/qualified/RejectsWrongModuleType.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, qualified]
aliases: [Qualified Rejects Wrong Module Type]
---

# Qualified Rejects Wrong Module Type

## Purpose and interface

Refusal fixture. Imports `Std.Time` as `T` and uses `T.Map[Str, Int]` as a return type. `Map` is a real type, but `Std.Time` does not declare it.

## Grill Log

- **Q:** How does this differ from the builtin case? **A:** The type exists, but in another module, so the qualified path must still fail on the module that is named.

## Referenced by

[[Qualified Rejects Builtin Through Module]]
