---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_arena.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, memory]
aliases: [VM Arena Header]
---

# VM Arena Header

## Purpose and interface

A bump allocator for the bytecode virtual machine. It hands out 8-byte aligned blocks from one
buffer. Rounding of sizes is checked for overflow, and the arena has a hard capacity ceiling.

Operations:

- `pudu_arena_init` takes a buffer and its capacity;
- `pudu_arena_alloc` and `pudu_arena_copy_bytes` allocate and copy;
- `pudu_arena_mark` and `pudu_arena_restore` roll back to a saved point, which matches the scope of a
  block;
- `pudu_arena_reset` discards everything at once, which is how a request's memory is released.

The header depends only on the instruction set header of the virtual machine.

## Grill Log

- **Q:** Why a bump allocator rather than the system allocator? **A:** Allocation in a request is
  a sequence of small blocks freed together, so one reset releases them all with no per-block
  bookkeeping.
- **Q:** Why does the arena have a capacity ceiling? **A:** A program that allocates without limit
  would exhaust memory; refusing at the ceiling gives the engine a fault it can report.

## Referenced by

[[Backend Runtime]]

## Text counts and reset (#1360)

The arena keeps the character counts of the last 8 texts of 64 bytes or more. ARENA_RESET forgets every count, because the texts they describe are given back. See [[pudu-vm-text]].