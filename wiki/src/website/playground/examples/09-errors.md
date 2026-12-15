---
type: module
path: "@root/website/playground/examples/09-errors.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Errors]
---

# Playground Example Errors

## Purpose and interface

Models a failure as a value. `percentage` returns `Result[Int, ParseError]` and refuses empty,
non-numeric, and out-of-range input. `average` applies `?` inside a loop so the first failure
leaves `average` with that `Err`. `report` prints either the average or an explanation of the
refusal.

## Grill Log

- **Q:** Why is the failure a sum type rather than a string? **A:** `explain` matches on each of
  the three cases, so the message for each refusal is chosen by the case that occurred.
- **Q:** Why does `percentage` return from inside a `match` arm? **A:** A non-numeric value has no
  number to continue with, so the `None` arm returns the `NotANumber` error from the function.

## Referenced by

website/playground/examples/08-control-flow · website/playground/examples/10-ownership
