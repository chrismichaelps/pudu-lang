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

## Engine entries: limit and running (#1325)

Every engine entry takes `limit` and `running`. `limit` is the number of back edges and calls the run may take;
a negative value means no count. `running` is a word the caller sets to 0 to stop the run, or NULL for a run that
cannot be stopped. When the count is spent, or `running` reads 0 at a back edge or a call, the run ends with
fault 7. The evaluator reaches the entries through [[Eval Vm Engine]]. The JIT modes that read `running` are
described in [[pudu-vm-jit]].

Resolved 2026-12-24, refs #1325.

- **Q:** Why check the stop word only at back edges and calls? **A:** Every unbounded run passes through one of
  them, and a straight-line region has no point at which stopping it would matter.
