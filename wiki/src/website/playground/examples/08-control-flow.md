---
type: module
path: "@root/website/playground/examples/08-control-flow.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Control Flow]
---

# Playground Example Control Flow

## Purpose and interface

Covers `match` over a sum with a guard-like `if` in an arm and an or-pattern (`Turn("left") |
Turn("right")`), `if let`, `let ... else` with an early `return`, `while`, a `loop` that yields a
value through `break`, and a labelled `break @rows` leaving an outer `for`.

## Grill Log

- **Q:** Why does `loop` use `break guess` rather than a mutable result variable? **A:** The loop is
  an expression; `break` with a value makes the result the loop's own value, bound directly to
  `power`.
- **Q:** Why label the outer loop? **A:** `break` without a label leaves only the inner loop; the
  `@rows` label lets the search stop both loops once the pair is found.

## Referenced by

website/playground/examples/07-collections · website/playground/examples/09-errors
