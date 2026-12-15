---
type: module
path: "@root/test-fixtures/qualified/RejectsBuiltinThroughModule.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, qualified]
aliases: [Qualified Rejects Builtin Through Module]
---

# Qualified Rejects Builtin Through Module

## Purpose and interface

Refusal fixture. Imports `Std.Map` as `Mp` and uses `Mp.Map[Str, Int]` as a return type. `Map` is built in and belongs to no module, so reaching it through `Std.Map` is refused.

## Grill Log

- **Q:** Why is the qualified path refused rather than accepted? **A:** `Std.Map` holds the functions that work on a map, not the type, so the built-in type cannot be named through that module.

## Referenced by

[[Testing]]
