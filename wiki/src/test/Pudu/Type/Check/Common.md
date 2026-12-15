---
type: module
path: "@root/test/Pudu/Type/Check/Common.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, helper]
aliases: [Type Check Common]
---

# Type Check Common

## Purpose and interface

Shared helpers for the type checker test groups. It provides:

- `compile` and `codes`, which compile a source text under the name `type.pudu` and return its diagnostic codes
- `codesOfExpression`, which places an expression inside a function body and returns its codes
- `typeOf` and `typeOfIn`, which report the rendered type of the widest expression in the region a given text occupies
- `region`, which locates the last occurrence of a text, the one in expression position when a name is declared and then used
- `diagnosticContract`, which checks that a single diagnostic has the expected code, message, help text, and start offset

Exports `codes`, `codesOf`, `codesOfExpression`, `compile`, `diagnosticContract`, `region`, `typeOf`, and `typeOfIn`.

## Grill Log

- **Q:** Why does `region` return the last occurrence rather than the first? **A:** A name is written in its declaration and again where it is used. The use is the expression whose type the test asks for, and the last occurrence is that use.
- **Q:** Why does `typeOfIn` report the widest expression inside the region? **A:** An expression can contain several typed sub-expressions with the same text. The widest one is the whole expression the author wrote, which is the type a reader expects.

## Referenced by

[[00-INDEX]]
