---
type: module
path: "@root/test-fixtures/stdlib/UsesFmt.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, text]
aliases: [Uses Fmt]
---

# Uses Fmt

## Purpose and interface

Checks the formatting specification: a spec given both a width and an alignment through the trait rather than the type, and the rendered result of each combination.

## Grill Log

- **Q:** Why go through the trait? **A:** A helper that shapes a spec need not name which kind of spec it is, so the trait path is the one the checks exercise.

## Referenced by

[[00-INDEX]]
