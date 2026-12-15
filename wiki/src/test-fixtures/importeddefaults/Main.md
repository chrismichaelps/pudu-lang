---
type: module
path: "@root/test-fixtures/importeddefaults/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, traits, defaults]
aliases: [Imported Defaults Main]
grammar: "[[grammar/pudu]]"
---

# Imported Defaults Main

## Purpose and interface

Importer side of the trait-default fixture. It imports only `Loud` from [[Imported Defaults Lib]] and
declares its own `shout`, which returns a different string. It implements `Loud[Int]` for `Bell`,
inheriting every default, and `Loud[Str]` for `Name`, overriding `twice`. `main` returns the number
of held checks, which is six when the inherited defaults and the override all behave as written.

## Grill Log

- **Q:** Why does `Name` override `twice` when the default already exists? **A:** The module comment
  states an implementation may still override a default it imports, and this fixture checks that the
  override takes effect while the other defaults remain inherited.

## Referenced by

[[Imported Defaults Lib]] · [[Testing]]
