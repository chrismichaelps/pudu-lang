---
type: module
path: "@root/test/Pudu/Frontend/RefinementSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, refinement]
aliases: [Refinement Spec]
---

# Refinement Spec

## Purpose and interface

Tests that a refinement type (a base type with a `where` condition on `self`) can be built only through its
generated `try` constructor. The spec compiles small programs against an in-memory dependency that exports
a refined port type, and checks the diagnostic codes:

- a direct record construction of a refinement type, in a branch or in a record update, is E1075 each time
  it occurs, both locally and when the type is imported selectively or qualified
- a program that builds the refinement through `try`, matches on the result, and reads `value` compiles with
  no diagnostics

Exports `refinementProperties`.

## Grill Log

- **Q:** Why is direct construction refused even when the literal satisfies the condition? **A:** The
  condition is checked at runtime only through the `try` constructor, which returns a result. A literal
  that happens to satisfy the condition would still bypass the check the type promises, so construction is
  refused and the value has to go through `try`.
- **Q:** Why is the same refusal applied to a qualified and a selective import? **A:** The guarantee has to
  hold wherever the type is named. Testing each import form ensures the restriction is not lost when a
  type reaches a module through an import rather than a local declaration.

## Referenced by

[[00-INDEX]]
