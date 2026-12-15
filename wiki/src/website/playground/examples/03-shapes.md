---
type: module
path: "@root/website/playground/examples/03-shapes.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Shapes]
---

# Playground Example Shapes

## Purpose and interface

Declares a `Point` record and a `Shape` sum type with three positional variants. `area` and `name`
take the shape by borrow (`&Shape`) and take it apart with `match`, including a triangle area
computed from the signed determinant. `main` collects the shapes in an array and accumulates a
mutable total with `var`.

## Grill Log

- **Q:** Why does `area` borrow its argument? **A:** The same shape is read twice in `main`, once for
  its area and once for its name, and a borrow lets both reads use the value without giving it up.

## Referenced by

website/playground/examples/02-functions · website/playground/examples/04-numbers
