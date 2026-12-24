---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_jit_x64.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, jit, x86_64]
aliases: [VM x86-64 JIT Header]
---

# VM x86-64 JIT Header

## Purpose and interface

The second-tier native compiler for integer loops in the bytecode virtual machine on x86-64, under
the System V calling convention. It compiles unboxed 64-bit integer loops only.

The entry point receives three arguments: a pointer to the register array, the loop limit, and a
pointer that receives the program counter of a fault. The loop keeps the register base, the limit,
the fault pointer and its iteration counter in callee-saved registers.

The header depends only on the instruction set header of the virtual machine.

## Grill Log

- **Q:** Why does the x86-64 compiler handle only unboxed integer loops? **A:** Those loops need no
  tag checks, so the machine code is a direct translation of the arithmetic.
- **Q:** Why report a fault through a pointer argument? **A:** The compiled loop cannot return a
  program counter directly, so the caller reads the fault location from the pointer it supplied.

Resolved 2026-12-24, refs #1325: the compiled loop follows the same three modes as the ARM64 compiler, no bound,
counted, and watched, and a watched loop reads the `running` word at each back edge. See [[pudu-vm-jit]].

## Referenced by

[[Backend Runtime]]
