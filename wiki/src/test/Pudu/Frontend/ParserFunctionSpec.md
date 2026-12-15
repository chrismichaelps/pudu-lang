---
type: module
path: "@root/test/Pudu/Frontend/ParserFunctionSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, function]
aliases: [Parser Function Spec]
---

# Parser Function Spec

## Purpose and interface

Tests for function declarations: signatures, parameter lists, bodies, recovery, and generic parameters. The
spec checks that:

- a signature keeps its visibility, its `async` marker, its parameters, and its return type; an absent return
  type is recorded as unspecified
- parameters take optional types and defaults, and one trailing comma is admitted
- a body may be a block or a single expression after `=`, and a brace on the line after the signature still
  belongs to the function
- a missing body is reported with E1032, a missing `)` with E1001, and an upper-case function name with E1012
- type parameters, bounds joined by `+`, and `where` clauses parse and keep their constraints
- a parameter list of several hundred entries is kept whole, and nested defaults that exceed the budget report
  E1099 once

Exports `parserFunctionProperties`.

## Grill Log

- **Q:** Why is an expression body after `=` a separate body form? **A:** A one-expression function has no
  block and no statements, so recording it as a block would add structure the author did not write.
- **Q:** Why is a function name with a capital letter refused? **A:** Function names are value names, and the
  capital form is reserved for types and constructors, so a function written that way would be read as one of
  them.

## Referenced by

[[00-INDEX]]
