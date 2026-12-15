---
type: module
path: "@root/test-fixtures/lifecycle/ImportedReplacement.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, lifecycle]
aliases: [Imported Replacement]
---

# Imported Replacement

## Purpose and interface

Lifecycle fixture for deprecated functions whose `@use_instead` names a replacement in an imported module. It imports `Std.Path` and marks two local functions deprecated, `glue` pointing at `Std.Path.join` and `stick` pointing at `Std.Path.glueAll`, each with a deprecation version and message.

## Grill Log

- **Q:** Can `@use_instead` name a qualified function from an imported module? **A:** The fixture uses that form, `Std.Path.join`, so the replacement is resolved through the import rather than the local module.

## Referenced by

[[architecture/SEMANTICS]]
