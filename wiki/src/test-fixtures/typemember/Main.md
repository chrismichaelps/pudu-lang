---
type: module
path: "@root/test-fixtures/typemember/Main.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, typemember, diagnostic]
aliases: [Type Member Main]
---

# Type Member Main

## Purpose and interface

Negative fixture for member access after a type name. A dot after a type is allowed for one purpose: naming a
variant the type declares. Its module declares `Colour = Red | Green` and `Thing = { a: Int }`.

The fixture contains four invalid member accesses, each of which the checker must reject: a variant that
`Colour` does not declare (`Colour.Purple`), a member on a record type that has none (`Thing.missing`), a
member on a built-in type (`Int.toInt32`), and a function from a module that was not imported
(`Option.unwrapOr`). The valid `Colour.Red` is included beside them.

## Grill Log

- **Q:** Why do these invalid accesses fail to compile rather than run? **A:** The source records that such
  accesses once compiled silently and failed where they ran. The fixture exists so the checker reports each
  one at compile time.

## Referenced by

[[Runtime Evaluation Spec]] · [[Pudu Grammar]]
