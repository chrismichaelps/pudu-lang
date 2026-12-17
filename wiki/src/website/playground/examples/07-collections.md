---
type: module
path: "@root/website/playground/examples/07-collections.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Collections]
---

# Playground Example Collections

## Purpose and interface

Covers ranges (`1..=10`), slices (`[0..3]`, `[7..]`), `filter`, `map`, `reduce`, and set literals
written `#{...}` with `size`, membership by `in`, `intersect`, and `union`. The example notes that
operations answer new arrays and leave the original unchanged.

## Grill Log

- **Q:** Why does the example build `squares` with a mutable `var` and `push`? **A:** Arrays do not
  change in place, so each `push` answers a new array that is rebound to the variable.

## Referenced by

website/playground/examples/06-words · website/playground/examples/08-control-flow
