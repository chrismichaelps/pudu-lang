---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_frames.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, calls]
aliases: [VM Call Frames Header]
---

# VM Call Frames Header

## Purpose and interface

The call stack of the bytecode virtual machine. It is a fixed-capacity stack of register windows
for the call, tail call and return instructions. No heap allocation happens on a call.

Each frame records the return program counter, the base register of its window, and the register
that receives the result. The stack depends on the instruction set and value headers.

## Grill Log

- **Q:** Why a fixed capacity rather than a growing stack? **A:** A growing stack would allocate in the
  middle of a call; the fixed size keeps calls free of allocation and turns overflow into a fault.
- **Q:** Why does a frame store the destination register? **A:** A return writes its result there, so
  the caller does not need to read the callee's state.

## Referenced by

[[Backend Runtime]]
