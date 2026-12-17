---
type: module
path: "@root/bench/eval/Records.pudu"
fidelity: Active
domain: "[[Runtime Benchmark Entry]]"
subsystem: "[[Benchmark Guide]]"
grammar: "[[grammar/pudu]]"
tags: [module, benchmark, runtime, records]
aliases: [Records Fixture]
---

# Records Fixture

## Purpose and interface

Runtime benchmark fixture for record construction and passing. The record type `Point` has two
`Int` fields. The function `step` returns a new `Point` from its argument and an increment. `main`
applies `step` 1,000,000 times with increments `i % 5` and prints the sum of the final fields. It is
one of the seven fixtures run by [[Runtime Benchmark Entry]].

## Grill Log

- **Q:** Why return a new record on each step rather than update a field? **A:** The fixture
  measures record allocation and copying through a function boundary on every iteration.

## Referenced by

[[Runtime Benchmark Entry]]
