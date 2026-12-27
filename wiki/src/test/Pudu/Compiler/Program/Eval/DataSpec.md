---
type: module
path: "@root/test/Pudu/Compiler/Program/Eval/DataSpec.hs"
fidelity: Active
tags: [module, test, eval]
aliases: [Data Spec]
---
# Data Spec

## Purpose and interface

`testDataEvaluation` runs the data programs of the evaluation suite and requires each rendered answer to equal its expected value. Each answer is one counterexample, so a mismatch names the program that changed.

## Changed expectations

The reading of columns, rows, nulls and mistyped values out of a result set now expects 32, where it expected 25.

## Grill Log

- **Q:** Why does the result-set expectation change from 25 to 32? **A:** The expected value is now the value the program renders, and the counterexample names the result-set reading it pins.
