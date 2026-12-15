---
type: module
path: "@root/bench/eval/Maps.pudu"
fidelity: Active
domain: "[[Runtime Benchmark Entry]]"
subsystem: "[[Benchmark Guide]]"
grammar: "[[grammar/pudu]]"
tags: [module, benchmark, runtime, maps]
aliases: [Maps Fixture]
---

# Maps Fixture

## Purpose and interface

Runtime benchmark fixture for map insertion and lookup. `main` inserts 300,000 entries into a
`Map[Int, Int]` with keys `i % 50000`, so later inserts overwrite earlier ones, then performs
300,000 lookups with keys `i % 60000`. Keys above 49,999 are never present, so those lookups take
the `None` branch. It prints the sum of the values found. It is one of the seven fixtures run by
[[Runtime Benchmark Entry]].

## Grill Log

- **Q:** Why look up keys beyond the inserted range? **A:** Misses are part of the workload: the
  fixture exercises the `None` arm as well as the `Some` arm of the lookup.

## Referenced by

[[Runtime Benchmark Entry]]
