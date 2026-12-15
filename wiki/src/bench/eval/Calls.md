---
type: module
path: "@root/bench/eval/Calls.pudu"
fidelity: Active
domain: "[[Runtime Benchmark Entry]]"
subsystem: "[[Benchmark Guide]]"
grammar: "[[grammar/pudu]]"
tags: [module, benchmark, runtime, calls]
aliases: [Calls Fixture]
---

# Calls Fixture

## Purpose and interface

Runtime benchmark fixture for recursive calls. `fib` is defined recursively with two self calls
per frame, and `main` prints `fib(27)`. It is one of the seven fixtures run by
[[Runtime Benchmark Entry]].

## Grill Log

- **Q:** Why a naive recursive Fibonacci rather than an iterative one? **A:** Each call makes two
  further calls, so the fixture measures frame creation and return on every step, which is the
  cost the recursive call path has to pay.

## Referenced by

[[Runtime Benchmark Entry]]
