---
type: module
path: "@root/website/playground/examples/11-traits.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Traits]
---

# Playground Example Traits

## Purpose and interface

Declares a `Describe` trait with one `describe` method and implements it for two record types,
`Deer` and `Bird`. `main` builds an `Array[dynamic Describe]` holding both kinds and calls
`describe` on each element, so one list carries values of different types.

## Grill Log

- **Q:** Why is the list typed `dynamic Describe` rather than a concrete type? **A:** A `Deer` and a
  `Bird` are different record types; the `dynamic` annotation lets one array hold either, with
  dispatch by the trait method at each element.

## Referenced by

website/playground/examples/10-ownership · website/playground/examples/12-generics
