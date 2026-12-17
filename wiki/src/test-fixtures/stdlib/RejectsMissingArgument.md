---
type: module
path: "@root/test-fixtures/stdlib/RejectsMissingArgument.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, rejection, calls]
aliases: [Rejects Missing Argument]
grammar: "[[grammar/pudu]]"
---

# Rejects Missing Argument

## Purpose and interface

Refusal fixture for a call that omits a required argument. `main` calls `add(1)`, which has two parameters, and `writeSum(10i32)` inside `unsafe(foreign)`, which has three. The file also keeps `greet("a")`, which omits a parameter that has a default, and `anyOf` with a predicate parameter that shares its name with a top-level function, which the file comments describe as valid. The file comment states that a call omitting an argument is a mistake where it is written, and that a defaulted parameter may be omitted.

## Grill Log

- **Q:** Why is an omitted argument refused at the call site rather than at run time? **A:** The file comment says the mistake is made where it is written. Defaulted parameters are the exception, so `greet("a")` is kept in the file as the accepted form beside the refused ones.

## Referenced by

[[00-INDEX]]
