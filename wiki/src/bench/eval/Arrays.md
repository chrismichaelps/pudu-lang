---
type: module
path: "@root/bench/eval/Arrays.pudu"
fidelity: Active
domain: "[[Runtime Benchmark Entry]]"
subsystem: "[[Benchmark Guide]]"
grammar: "[[grammar/pudu]]"
tags: [module, benchmark, runtime, arrays]
aliases: [Arrays Fixture]
---

# Arrays Fixture

## Purpose and interface

Runtime benchmark fixture for array growth and reads. `main` appends the integers 0 to 499,999
to an array with `push`, sums the array with a `for` loop, sums it again by index, and prints the
total. It is one of the seven fixtures run by [[Runtime Benchmark Entry]].

## Grill Log

- **Q:** Why build the array by reassigning `a = a.push(i)` rather than mutating in place?
  **A:** The fixture measures the cost of growth through the value form that programs use, so
  each step produces a new array value and the timing includes that cost.

## Referenced by

[[Runtime Benchmark Entry]]
