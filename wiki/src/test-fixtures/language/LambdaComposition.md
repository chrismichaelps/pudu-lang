---
type: module
path: "@root/test-fixtures/language/LambdaComposition.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, closures]
aliases: [Lambda Composition]
---

# Lambda Composition

## Purpose and interface

Executable fixture for function literals used as values: composed, chained, stored in arrays,
returned by a `match`, and passed to range and array methods. Declared functions `compose`, `twice`,
`applyTimes`, `adder`, `pick`, and `foldArray` take literals as arguments. `main` returns the sum of
their results and checks each combination through a single total.

## Grill Log

- **Q:** How does a literal recurse when it cannot name itself? **A:** Through a declared function.
  `applyTimes` takes the step as a parameter and calls itself, which the file's doc comment gives as
  the arrangement for a named step.

## Referenced by

[[architecture/SEMANTICS]]
