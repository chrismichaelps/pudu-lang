---
type: module
path: "@root/test-fixtures/stdlib/UsesDotenvAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, configuration]
aliases: [Uses Dotenv All]
---

# Uses Dotenv All

## Purpose and interface

Checks every export of the dotenv parser. Comments and blank lines are not entries, entries keep their written order, each quoting rule is checked, and malformed input is refused with an explanation.

## Grill Log

- **Q:** Are comments and blank lines entries? **A:** No. The fixture requires that the parsed list holds only key and value pairs in the order they were written.

## Referenced by

[[00-INDEX]]
