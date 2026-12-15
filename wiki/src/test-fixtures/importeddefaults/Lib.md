---
type: module
path: "@root/test-fixtures/importeddefaults/Lib.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, traits, defaults]
aliases: [Imported Defaults Lib]
grammar: "[[grammar/pudu]]"
---

# Imported Defaults Lib

## Purpose and interface

Library side of the trait-default fixture. It defines a private helper `shout` and an exported trait
`Loud[T]` with one required method `word` and three default methods: `loudly` calls `shout`, `wrapped`
builds a `Wrapped[T]` record, and `twice` returns a pair of two `word` results. The exported
`Wrapped[T]` record is also used by the importer.

## Grill Log

- **Q:** Which `shout` does an inherited default call when the importer declares its own? **A:** The
  module comment states that a default must still call this module's private helper, so the importer's
  same-named function does not capture it.

## Referenced by

[[Imported Defaults Main]] · [[Testing]]
