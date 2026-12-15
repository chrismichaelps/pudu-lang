---
type: module
path: "@root/test-fixtures/program29/Values.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, program29]
aliases: [Program29 Values]
---

# Program29 Values

## Purpose and interface

Importer fixture. Imports `User`, the function `displayName`, and the constant `ANSWER` from [[Program29 A]], then uses them in `run` and `answerValue`.

## Grill Log

- **Q:** Why import a type, a function, and a constant together? **A:** To check that exported values cross the module boundary alongside exported types.

## Referenced by

[[Program29 A]]
