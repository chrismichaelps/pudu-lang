---
type: module
path: "@root/test-fixtures/stdlib/RunsStd.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, runtime]
aliases: [Runs Std]
grammar: "[[grammar/pudu]]"
---

# Runs Std

## Purpose and interface

Runtime fixture that calls standard-library functions and returns one integer. It imports `sumOr` and `sorted` from `Std.List` by name and `Std.Math` as `Math`. `main` sorts a literal array, takes the greatest common divisor of the sum and 12, adds the first sorted element, and adds `Math.pow(2, 5)`. For the given input the returned value is 2 + 1 + 32 = 35.

## Grill Log

- **Q:** Why does the fixture combine several results into one return value? **A:** A single returned integer makes the run checkable from the exit status. Each part of the sum exercises a different import, so a failure in any of them changes the total.

## Referenced by

[[00-INDEX]]
