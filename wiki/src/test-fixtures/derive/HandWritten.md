---
type: module
path: "@root/test-fixtures/derive/HandWritten.pudu"
fidelity: Active
tags: [fixture, derive, strategy]
aliases: [Hand Written Fixture]
---
# Hand Written Fixture

## Purpose and interface

Derive a record strategy from an imported module and read fields whose implementations are written by hand in another module, with an inherited default and a generic wrapper. `main` joins the fault texts of a table, of a wrapped sealed value, and of direct Int and sealed values, with semicolons between the answers.

## Algorithm

Run the checked code in both evaluators and the native build. The joined answer is `row size too big, row seal sealed, row inner too big, count too big;row seal sealed;sealed;too big;sealed`.

## Grill Log

- **Q:** Why does the table's derived strategy sit in another module than its fields' implementations? **A:** The derived implementation belongs to the strategy's module, while the field implementations are written in the held module, which the fixture imports.

## Referenced by

[[Derive Library Spec]]
