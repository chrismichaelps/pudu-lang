---
type: module
path: "@root/test-fixtures/stdlib/TypesNamingModules.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, names, imports]
aliases: [Types Naming Modules]
grammar: "[[grammar/pudu]]"
---

# Types Naming Modules

## Purpose and interface

Resolution fixture for types that share a name with a standard-library module. It imports `Std.Bool`, `Std.Bytes`, `Std.Char`, `Std.Decimal`, `Std.Map`, `Std.Option`, `Std.Result`, and `Std.Set` under those names, then uses the `Result` and `Option` types and their `unwrapOr` functions in `main`. The file comment states that the import resolves and draws no warning, which is the form the missing-import diagnostic recommends.

## Grill Log

- **Q:** Why do the imports keep the module names when the same spellings are also type names? **A:** The file comment says a missing-import diagnostic advises this form, so the fixture confirms the advised import resolves without a warning.

## Referenced by

[[00-INDEX]]
