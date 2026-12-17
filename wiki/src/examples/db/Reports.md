---
type: module
path: "@root/examples/db/Reports.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, database]
aliases: [Reports]
---

# Reports

## Purpose and interface

Example program that builds reporting queries as flat `Shape.Select` records and runs them against the SQLite
database left by `Orders.pudu`. Queries cover a four-table join with an aggregate and grouping, a `having`
clause written as a number and as text, left and inner joins, `distinct`, a paged result, and a hostile value
passed as a bound parameter. Four hostile names (table, join target, aggregate, comparison) must be refused
when the query is built. The program counts the checks that hold and prints the total.

## Grill Log

- **Q:** Why does the having bar use `Shape.isNumber` and not `Shape.is` with text? **A:** The bar crosses as
  text under `is`, and SQLite orders all numbers before all text, so the comparison is false for every sum.
  `isNumber` sends a number, and both backends agree. The text form is kept as a check that expects zero rows.
- **Q:** Why is the spend total 49.75 and not 84? **A:** `over` aggregates a column, so `sum` adds
  `products.unit_price` without multiplying by quantity. The file states this in a note beside the check.
- **Q:** Why are the combinator forms not used for these queries? **A:** Each combinator wraps the previous
  query, so nesting deepens with every clause. A single record keeps the clauses at one indentation.

## Referenced by

examples/README · [[Orders]] · [[Orm]]
