---
type: module
path: "@root/test/Pudu/Frontend/ParserExpression/ControlSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, parser, expression, control]
aliases: [Parser Expression Control Spec]
---

# Parser Expression Control Spec

## Purpose and interface

Tests for control-flow expressions: unary borrow with prefix operators, conditionals, `if let`, `match`,
`while`, `loop`, `for`, and labels on loops. The spec checks that:

- a borrow applied to a negation keeps that nesting, and `if` with `else if` parses as one conditional
- `if let` binds one pattern and keeps its subject and optional `else`; chained `else if let` nests
- `if let` with a pattern that always matches is refused with E1056, pointing at the pattern, with help
  suggesting `let`
- a missing pattern reports E1050, and a missing `=` reports E1001 once
- `match` arms hold patterns, optional guards, and bodies; a label attaches to the loop that follows it
- a label that names no loop is refused with E1053 where it is written
- an ambiguous operator inside a condition, a loop subject, a match scrutinee, a guard, or an arm body is
  reported once with E1055 and the enclosing construct keeps its structure

Exports the control-flow test functions and `controlProperties`.

## Grill Log

- **Q:** Why is an always-matching `if let` an error? **A:** It would never take its `else` branch, so the
  construct is a plain binding written as a conditional. The diagnostic points the author at `let`.
- **Q:** Why does a label on a non-loop expression get its own code? **A:** A break or continue names its
  loop by label at the point it is used, so a label that names nothing would silently target the wrong loop
  if it were ignored.

## Referenced by

[[00-INDEX]]
