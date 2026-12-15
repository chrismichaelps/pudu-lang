---
type: module
path: "@root/bench/eval/Iterate.pudu"
fidelity: Active
domain: "[[Runtime Benchmark Entry]]"
subsystem: "[[Benchmark Guide]]"
grammar: "[[grammar/pudu]]"
tags: [module, benchmark, runtime, iteration]
aliases: [Iterate Fixture]
---

# Iterate Fixture

## Purpose and interface

Runtime benchmark fixture for iteration. `main` builds an array of 200,000 values (each `i % 13`),
then sums it twice: once with a `for` loop whose body unwraps each element through an
`if let Some(...)` pattern, and once by index in a `while` loop. It prints the total. It is one of
the seven fixtures run by [[Runtime Benchmark Entry]].

## Grill Log

- **Q:** Why wrap each element in `Some` and match it back out? **A:** The fixture measures the
  cost of pattern matching inside a loop body, not only of the arithmetic.
- **Q:** Why sum the same array both ways? **A:** Iteration through the `for` protocol and direct
  indexing are timed against the same data, so the difference between them is visible.

## Referenced by

[[Runtime Benchmark Entry]]
