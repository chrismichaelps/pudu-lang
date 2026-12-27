---
type: module
path: "@root/test/Pudu/Type/Check/OperandSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, type-checker, operators]
aliases: [Type Check Operand Spec]
---

# Type Check Operand Spec

## Purpose and interface

Exports `operandProperties`, `testOperandClasses` and `testOperandInference`. The properties are registered in [[Type Test Coordinator]].

- `testOperandClasses` checks every binary and unary operator over one type of each kind the language has. A type in the operator's class has no diagnostics, and any other has exactly one `E3119`.
- `testOperandInference` checks the cases inference decides: two number types are `E3001`, a type parameter is left to its use, a closure parameter settled after the operator is refused or admitted by its later type, a borrow is judged as what it borrows, a compound assignment is judged as its operator, one mistake gives one diagnostic, and a literal takes the type beside it.

## Grill Log

- **Q:** Why the whole product of operators and types? **A:** The rule is a table, and a wrong row is only seen by a case that reads that row. Each case is one small program through the checker.
- **Q:** How is the table known to agree with evaluation? **A:** The runtime refusals are held by [[Backend Operand Programs]], which reaches them through a type parameter.

## Referenced by

[[src/test/_MOC]] · [[Type Check Operand]] · [[Type Test Coordinator]]
