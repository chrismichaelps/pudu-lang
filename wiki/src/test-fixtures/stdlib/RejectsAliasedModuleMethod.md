---
type: module
path: "@root/test-fixtures/stdlib/RejectsAliasedModuleMethod.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, rejection, methods]
aliases: [Rejects Aliased Module Method]
grammar: "[[grammar/pudu]]"
---

# Rejects Aliased Module Method

## Purpose and interface

Refusal fixture for a module imported under the name of a built-in type. It imports `Std.Option` as `Option` and calls both `maybe().map(...)`, a method on an `Option` value, and `Option.map(...)`, the module function. The file records that a module named like a built-in type lends that type no methods, so the two forms must stay separate.

## Grill Log

- **Q:** Why must the alias `Option` not provide methods on `Option` values? **A:** The alias names a module, and a method is a property of the value. Treating the module name as a source of value methods would make `Option.map` and `value.map` the same name with two meanings.

## Referenced by

[[00-INDEX]]
