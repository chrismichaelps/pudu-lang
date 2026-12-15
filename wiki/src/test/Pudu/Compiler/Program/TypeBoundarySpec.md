---
type: module
path: "@root/test/Pudu/Compiler/Program/TypeBoundarySpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, compiler, types]
aliases: [Type Boundary Spec]
---

# Type Boundary Spec

## Purpose and interface

Property tests for the boundary between types and runtime values at the program level. Three
groups are checked:

- Type-only names are refused where a value is expected, with a fixed diagnostic code for each
  category and the advised imports matching the fixture source.
- A qualified type name is judged only against a module the compiler actually read. Built-in types
  reached through a module, undeclared names, and types asked of the wrong module are reported;
  types a module declares are accepted.
- A REPL session loading a module keeps the graph interfaces of that module, and an entry submitted
  afterwards can use the loaded types.

Exports `typeBoundaryProperties`, and the named tests `testQualifiedTypeNames`,
`testReplLoadContext`, and `testTypeNamesAreNotValues`.

## Grill Log

- **Q:** Why must an unfound qualified type stay silent when no interface is available? **A:** A type
  the module really declares looks the same as one it does not when the interface was never read. An
  earlier attempt could not tell these apart and reported correct code in the standard library, so
  the rule only fires once the module's interface is present.
- **Q:** Why does this spec live apart from the other type-checking specs? **A:** Those compile a
  module alone with no interfaces, where this rule deliberately reports nothing. Qualified-name checks
  need the program context, so they are tested in the program-level group.

## Referenced by

[[00-INDEX]]
