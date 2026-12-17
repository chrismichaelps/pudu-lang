---
type: module
path: "@root/test-fixtures/aliasfield/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, alias]
aliases: [Alias Field Main]
---

# Alias Field Main

## Purpose and interface

Executable fixture for aliases reached through a record. `main` builds a `Holder` with a literal name and a
function, rebuilds it with `Names.named()` as the name, reads the function back through the field, and returns
`held.name.length() * 10 + admits("abc")`. The expected result is 43.

## Grill Log

- **Q:** Why read the function back through the field? **A:** The field's type is an alias of a function type, so
  calling the value read from the field checks that the alias carries its function type through a record.

## Referenced by

aliasfield/Lib/Holder · aliasfield/Lib/Names
