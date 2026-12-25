---
type: module
path: "@root/test-fixtures/stdlib/StdTypesAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, types, verification]
aliases: [Std Types All]
grammar: "[[grammar/pudu]]"
---

# Std Types All

## Purpose and interface

Verification fixture for every exported template across `Std.Types` and its submodules: Record, Function, Tuple, Union, Logic, Ui, and Web. The file header describes it as production verification covering every exported template. It declares domain types, instantiates each template as a type alias, builds sample values, and in `main` checks them in eight groups through `assertEq`, which panics on a mismatch. The final `print` reports the number of checks that held. The `ServerLimits[Server.Server]` value it builds now states `connections`.

## Grill Log

- **Q:** Why does each group compare a sum against a fixed total instead of checking values one at a time? **A:** `assertEq` panics when a value differs, so a broken template stops the run. Each group's expected total is a single number, which keeps the check short while still covering every template in the group.

## Referenced by

[[00-INDEX]]
