---
type: module
path: "@root/test/Pudu/Frontend/ShapeBoundSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, templates, macros]
aliases: [Shape Bound Spec]
---

# Shape Bound Spec

## Purpose and interface

Exports `shapeBoundProperties`, registered in [[Repository Test Runner]].

- `positions` lists every position an expression may stand in. One test puts a shape-bounded call in each and another a macro call.
- `testShapeBoundNames` covers a use as a value, one without its type argument, a type without the shape, names that hide the function, a name the caller binds, and a recursive function.
- `testShapeBoundBodies` covers bodies checked where they are written, and the bounds that have no type of their own to check with.

## Grill Log

- **Q:** Why one list for both? **A:** Both passes use [[Syntax Rewrite]], and a position missing from it is missing for both.

## Referenced by

[[src/test/_MOC]] · [[Expand Template]]
