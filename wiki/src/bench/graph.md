---
type: module
path: "@root/bench/graph.mjs"
fidelity: Active
domain: "[[Compiler Benchmark]]"
subsystem: "[[Benchmark Guide]]"
tags: [module, benchmark, compiler, modules]
aliases: [Module Graph Benchmark]
---

# Module Graph Benchmark

## Purpose

Measure how checking a program grows with the number of modules it is made of. The script writes a
sparse graph of generated modules into a temporary workspace, runs the compiler's `check` command
on the entry module, and reports time and allocation at each size.

## Interface

Usage: `node bench/graph.mjs <path-to-pudu> [--sizes 25,50,100,200] [--json]`

Each generated module imports the module before it and the module at half its index. It declares
a record, a sum type, a trait with a default method, an implementation, and two functions that use
the imports. The entry module calls into the last module.

Each size is checked three times and the fastest run is kept. The allocation figure is read from
the compiler's runtime statistics. Text output prints the time and allocation ratio against the
previous size, but only where the previous time was at least 20 ms. A size that fails to check is
reported with the first line of the compiler's output.

## Grill Log

- **Q:** Why report allocation beside time? **A:** Allocation is what the collector pays for and
  does not vary with machine load, so it is a steadier signal than time alone.
- **Q:** Why build a sparse graph rather than a chain? **A:** Each module imports two others, so the
  checker has to reuse interfaces from more than one import path, as it does in real programs.
- **Q:** Why is the fastest of three samples kept? **A:** A single pause while other work runs
  inflates a sample; the minimum is the least disturbed run.

## Referenced by

[[Compiler Benchmark]]
