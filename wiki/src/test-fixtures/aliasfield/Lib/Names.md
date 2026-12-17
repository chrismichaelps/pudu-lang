---
type: module
path: "@root/test-fixtures/aliasfield/Lib/Names.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, alias]
aliases: [Alias Field Names]
---

# Alias Field Names

## Purpose and interface

Declares two exported aliases: `Name` for `Str` and `Gate` for a function from `Str` to `Int`. It also exports the
function `named`, which returns the text `"pudu"` typed as `Name`. The aliases are used by `Lib.Holder` and by the
fixture's `Main`.

## Grill Log

- **Q:** Why does `named` return the alias and not `Str`? **A:** The return type is the thing under test, so it is
  declared with the alias to check that the alias unifies with text at the call site.

## Referenced by

aliasfield/Lib/Holder · aliasfield/Main
