---
type: module
path: "@root/test-fixtures/language/LambdaForms.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, language, closures, syntax]
aliases: [Lambda Forms]
---

# Lambda Forms

## Purpose and interface

Executable fixture for every spelling of a function literal and every position a literal can be
written. Short (`|n| ...`) and long (`fn(n: Int) => ...`) forms are paired for parameters, typed
parameters, zero parameters, several parameters, Unicode parameter names, block bodies, and control
expression bodies. Literals also appear as array elements, record fields, tuple members, map values,
match arms, and block results. `main` returns the sum of all answers.

## Grill Log

- **Q:** Do the short and long spellings build the same value? **A:** The fixture writes each pair
  both ways and adds both answers, so a difference between the two forms changes the total rather
  than passing unnoticed.

## Referenced by

[[architecture/SEMANTICS]]
