---
type: module
path: "@root/test/Pudu/Backend/OperandPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, test, backend, conformance, operators]
aliases: [Backend Operand Programs]
---

# Backend Operand Programs

## Purpose and interface

Export `operandRefusalPrograms :: [(String, Text)]`, the programs whose operator fails on the value a type parameter holds. [[Backend Native Tests]] and [[Native Frame Lowering Tests]] run them and compare output, diagnostic, span and status with the interpreter.

## Coverage

`heldValues` lists one value of each kind and `operations` one operator of each family with the kinds it is defined on. The programs are every remaining pair. Written cases add a tuple that holds a function, operands that print before the refusal, an operand failure that comes first, a refusal inside a macro, one after a wide name and a tab, and one through a borrow.

## Grill Log

- **Q:** Why through a type parameter? **A:** [[Type Check Operand]] refuses an operator on a type it is not defined on, so a program that names the type never runs. A type parameter is judged by its use, which is where the runtime refusal remains reachable.
- **Q:** Why one table instead of a list in the corpus of each type? **A:** The refusal is a property of the operator and the kind of value. A table covers every pair, and a new kind is one row.

## Referenced by

[[Backend Native Tests]] · [[Type Check Operand]] · [[src/test/_MOC]]
