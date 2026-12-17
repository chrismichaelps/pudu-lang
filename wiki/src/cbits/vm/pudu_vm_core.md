---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_core.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, engine]
aliases: [VM Core Engines]
---

# VM Core Engines

## Purpose and interface

The two interpreters of the Pudu bytecode virtual machine. Dispatch uses computed gotos where the
compiler supports them.

- `pudu_vm_exec` runs unboxed 64-bit integer registers. It handles loops, ranges, bitwise and shift
  operations, and checked 64-bit arithmetic.
- `pudu_vm_exec_tagged` runs the full language. Its values are tagged; it supports arena allocation,
  call frames, floating point, arrays, flat records and zero-copy strings.

A recursive call engine for pure integer functions uses a direct frame pointer and a memo table
that is local to each thread. Each memo entry carries a generation stamp, so a new run invalidates
the whole table without clearing it.

The file depends on the instruction set, arena, value, operations and frame headers.

## Grill Log

- **Q:** Why two engines? **A:** The unboxed engine handles integer loops with no tag checks, and
  the tagged engine handles everything else; a program uses whichever its code needs.
- **Q:** Why does the memo table use a generation stamp? **A:** A stamp change invalidates every
  entry at once, which is cheaper than clearing the table between runs.

## Referenced by

[[Backend Runtime]]
