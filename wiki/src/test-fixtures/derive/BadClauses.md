---
type: module
path: "@root/test-fixtures/derive/BadClauses.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, negative]
aliases: [Derive Bad Clauses]
---

# Derive Bad Clauses

## Purpose and interface

Negative fixture for malformed derive clauses. It contains a sealed trait, a type that lists the same derive twice,
a type with an empty derive list, a field with a JSON attribute whose argument is not a string, and a derive
declaration that names the table form `T: Table` with an empty body. The checker must refuse each clause. No `main`
is declared.

## Grill Log

- **Q:** Why is a duplicated derive refused rather than ignored? **A:** A repeated strategy would produce two
  implementations of one trait for one type, so the clause is an error.

## Referenced by

[[Derive Mistake]] · derive/UnknownNames
