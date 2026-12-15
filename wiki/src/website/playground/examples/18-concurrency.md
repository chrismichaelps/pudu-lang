---
type: module
path: "@root/website/playground/examples/18-concurrency.pudu"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, website, playground, example]
aliases: [Playground Example Concurrency]
---

# Playground Example Concurrency

## Purpose and interface

Uses an `export async fn main` returning `Result[Int, Str]`. An `async with scope` block starts two
`scoreFor` tasks and awaits both, so the tasks cannot outlive the scope. `Concurrent.mapBounded`
runs `slowSquare` over five inputs with four workers and returns results in input order. A bounded
`Channel` of capacity eight receives three words, is closed, and is drained in order.

## Grill Log

- **Q:** Why are the tasks awaited inside the scope? **A:** A task started in a scope cannot outlive
  it, so the scope's value is available only after both awaits complete.
- **Q:** Why does `mapBounded` return results in input order? **A:** The worker count limits how
  many run at once; the output order is fixed so the printed list is the same on every run.

## Referenced by

website/playground/examples/17-http · website/playground/examples/19-time-and-randomness
