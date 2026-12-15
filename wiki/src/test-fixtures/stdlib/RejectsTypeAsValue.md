---
type: module
path: "@root/test-fixtures/stdlib/RejectsTypeAsValue.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/SEMANTICS]]"
tags: [module, fixture, stdlib, rejection, names]
aliases: [Rejects Type As Value]
grammar: "[[grammar/pudu]]"
---

# Rejects Type As Value

## Purpose and interface

Refusal fixture for a type name used where a value is expected. It covers a built-in type (`Int32`), a prelude type (`Sync`), and a type declared in the module (`Local`), each used bare as a value and as a call target. Each of the six functions is a separate case, so every position and every kind of type name is exercised.

## Grill Log

- **Q:** Why does the fixture cover built-in, prelude, and declared types separately? **A:** Each kind of type name is bound through a different route. Checking all three in the same two positions shows that the refusal does not depend on where the name came from.

## Referenced by

[[00-INDEX]]
