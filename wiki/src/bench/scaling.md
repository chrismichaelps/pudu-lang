---
type: module
path: "@root/bench/scaling.mjs"
fidelity: Active
domain: "[[Compiler Benchmark]]"
subsystem: "[[Benchmark Guide]]"
tags: [module, benchmark, compiler, scaling]
aliases: [Scaling Benchmark]
---

# Scaling Benchmark

## Purpose

Measure how the compiler's cost grows with the size of its input. The script generates programs
of increasing size for each named case and runs the compiler on each, so a growth rate shows up as
a ratio between sizes.

## Interface

Usage: `node bench/scaling.mjs <path-to-pudu> [--sizes 4000,8000,16000,32000] [--json]`

Each case is a generator from a size to a Pudu module, plus the compiler command to run on it
(`check` or `run`) and the unit being counted. The cases cover parsing and checking of many
declarations, parsing and checking of many statements in one body, and evaluation of a counting
loop.

## Grill Log

- **Q:** Why measure growth rather than absolute time? **A:** Earlier large gains were changes in
  how cost grew with input size, which a single timing would not reveal.
- **Q:** Why does a doubling that costs more than twice as much count as a signal? **A:** Cost
  proportional to input size doubles when the input doubles; anything more points at a step that
  scans or copies more than once.

## Referenced by

[[Compiler Benchmark]]
