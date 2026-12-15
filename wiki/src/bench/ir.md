---
type: module
path: "@root/bench/ir.sh"
fidelity: Active
domain: "[[Compiler Benchmark]]"
subsystem: "[[Benchmark Guide]]"
tags: [module, benchmark, compiler, ir]
aliases: [Intermediate Form Dump Script]
---

# Intermediate Form Dump Script

## Purpose

Show the compiler's own intermediate forms for one module, so an optimisation can be judged
against the code that was actually emitted. The script exists because a Pudu program has no
machine code of its own; the compiler that runs it does.

## Interface

Usage:

- `bench/ir.sh <Module.Name>` dumps every stage.
- `bench/ir.sh <Module.Name> --stage core` dumps one stage. Valid stages are `core`, `stg`, `cmm`,
  `asm` and `all`.
- `bench/ir.sh <Module.Name> --find <name>` narrows the output to one name.

The stages are read in this order: `core` shows what the optimiser made of the source, `stg` shows
the same after the final transformations with allocation explicit, `cmm` shows the imperative form,
and `asm` shows the instructions.

The module name is mapped to a source path under `src/`; an unknown module is refused with exit
status 2.

## Algorithm

The script builds the library at the shipped optimisation level into a separate build directory
(`dist-ir`) with dump flags, so every module is compiled and dumped. Later runs reuse that
directory. A failed build prints a message and exits with status 1.

## Negative Logic (Prohibited Paths)

- No dump at the unoptimised level. Intermediate forms read there describe a program nobody runs.
- No reuse of the ordinary build directory. Its record would skip compilation and leave the dumps
  empty.

## Grill Log

- **Q:** Why a separate build directory? **A:** The ordinary build trusts its own record over the
  file system, so a directory without that record is the only way to force every module to be
  compiled and dumped.
- **Q:** Why dump at the shipped optimisation level? **A:** Most wins are visible only in the forms
  that survive the optimiser; a dump from a lower level shows a different program.

## Referenced by

[[Compiler Benchmark]] · [[Profile Script]]
