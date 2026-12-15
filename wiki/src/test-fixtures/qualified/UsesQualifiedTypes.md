---
type: module
path: "@root/test-fixtures/qualified/UsesQualifiedTypes.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, qualified]
aliases: [Qualified Uses Qualified Types]
---

# Qualified Uses Qualified Types

## Purpose and interface

Accepting fixture. Imports `Std.Text.Parse` as `P` and `Std.Time` as `T`. It uses the declared record `T.Date` through the alias, the generic alias `P.Parser[Int]`, and the functions `P.run` and `P.integer`. `main` returns 3 when both checks pass.

## Grill Log

- **Q:** Why include both a declared type and an alias? **A:** The file comment separates a type its module declares from a generic one that is an alias, and the fixture covers each form through the qualified path.

## Referenced by

[[Testing]]
