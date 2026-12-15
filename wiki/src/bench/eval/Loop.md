---
type: module
path: "@root/bench/eval/Loop.pudu"
fidelity: Active
domain: "[[Runtime Benchmark Entry]]"
subsystem: "[[Benchmark Guide]]"
grammar: "[[grammar/pudu]]"
tags: [module, benchmark, runtime, loop]
aliases: [Loop Fixture]
---

# Loop Fixture

## Purpose and interface

Runtime benchmark fixture for a plain `while` loop with integer arithmetic. `main` runs 3,000,000
iterations, adding `(i % 7) * 3` to a total on each, and prints the total. It is one of the seven
fixtures run by [[Runtime Benchmark Entry]].

## Grill Log

- **Q:** Why no collection or call inside the loop? **A:** The fixture isolates the cost of the
  loop itself: the condition, the increment, and integer remainder and multiplication.

## Referenced by

[[Runtime Benchmark Entry]]
