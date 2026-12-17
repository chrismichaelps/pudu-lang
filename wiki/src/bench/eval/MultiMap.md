---
type: module
path: "@root/bench/eval/MultiMap.pudu"
fidelity: Active
domain: "[[Runtime Benchmark Entry]]"
subsystem: "[[Benchmark Guide]]"
grammar: "[[grammar/pudu]]"
tags: [module, benchmark, runtime, multimap]
aliases: [MultiMap Fixture]
---

# MultiMap Fixture

## Purpose and interface

Runtime benchmark fixture for `Std.MultiMap`. `main` adds 640,000 values to a multimap under
keys `i % 100`, then checks 640,000 pairs with `contains` and counts the hits. It prints the hit
count. The helper `u64` converts an `Int` to `UInt64` through `convertInteger`, falling back to
zero on refusal. It is one of the seven fixtures run by [[Runtime Benchmark Entry]].

## Grill Log

- **Q:** Why 100 keys for 640,000 values? **A:** Each key holds many values, so the fixture
  measures growth of the per-key collections, not only the key lookup.

## Referenced by

[[Runtime Benchmark Entry]]
