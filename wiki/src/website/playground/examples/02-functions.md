---
type: module
path: "@root/website/playground/examples/02-functions.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Functions]
---

# Playground Example Functions

## Purpose and interface

Shows function forms in one program: an expression body (`square`), a default parameter
(`greet`), recursion (`fibonacci`), a function parameter typed `fn(Int) -> Int`, a function
returned from a function (`adder`), and the short `|x|` closure form passed to `filter` and
`reduce`.

## Grill Log

- **Q:** Why does `adder` return a closure rather than a value? **A:** It shows that a function
  type is an ordinary type: `applyTwice` takes both a named function (`square`) and a returned
  closure (`addTen`) through the same parameter.

## Referenced by

website/playground/examples/01-hello · website/playground/examples/03-shapes
