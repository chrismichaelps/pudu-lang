---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_jit_real.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
layer: 2
tags: [module, native, vm, jit, arm64, float]
aliases: [VM JIT Real]
---

# VM JIT Real

## Purpose and interface

Layer 2 of the ARM64 generator for tagged regions. It emits the machine code of the float instructions that the
generator can encode in one word: ROUND, INT_TO_FLOAT, FLOAT_TO_INT, FLOAT_BITS and BITS_FLOAT. It holds three
functions, one for each shape of instruction, and each one takes the operands from the register plan and the slot
access of [[pudu_vm_jit_slots]].

| Function | Instruction | Role |
|---|---|---|
| `tag_round` | ROUND | one of five rounding instructions, chosen by the rounding mode |
| `tag_to_real` | INT_TO_FLOAT or BITS_FLOAT | converts a word to a float, or copies its bits |
| `tag_to_word` | FLOAT_TO_INT or FLOAT_BITS | converts a float to a word, or copies its bits |

The header is included by [[pudu_vm_jit_tagged]], which dispatches the five opcodes to these functions from its
instruction switch. It depends on the slot header [[pudu_vm_jit_slots]], and through it on the encoders of
[[pudu_vm_a64]].

## Representation

`tag_round` holds a table of five encodings, in the order of the rounding modes of [[pudu_vm_isa]]: round toward minus
infinity, toward plus infinity, toward zero, to nearest with ties away, and to nearest with ties to even. The mode is
the last operand of the instruction, so the table is indexed by it with no branch on the value.

`tag_to_real` emits a signed convert to float for INT_TO_FLOAT, and a move of the bits into a float register for
BITS_FLOAT. `tag_to_word` emits a convert with rounding toward zero to a word for FLOAT_TO_INT, and a move of the bits
out of the float register for FLOAT_BITS. The bit moves keep the eight bytes unchanged.

## Algorithm and invariants

Each function reads its source operand with a read of the matching kind, takes a register for the destination from the
slot layer, emits one word, and then marks the destination as written. The reads and writes use the same functions as
the other float instructions, so the holds and saves of [[pudu_vm_plan]] apply without a special case.

The conversion to a word uses rounding toward zero. The language-level `toInt` tests the range before this conversion,
so the result is only used for values that fit.

## Failures and negative logic

- A rounding mode outside the table is not emitted here. [[pudu_vm_plan]] refuses a region whose ROUND names a mode
  of `PUDU_ROUND_COUNT` or more before the generator runs.
- MATH is not in this header. The generator refuses it, and the region runs in the interpreter.

## Dependencies and consumers

Requires [[pudu_vm_jit_slots]]. Consumed by [[pudu_vm_jit_tagged]]. The plan of [[pudu_vm_plan]] decides which of the
five opcodes a region may contain.

## Resolved Grill Log

Resolved 2026-12-26, refs #1418.

- **Q:** Why a table of five encodings and not five functions? **A:** The mode is data in the instruction, so one indexed
  lookup chooses the encoding without a branch for each mode.
- **Q:** Why do the bit moves not check the value? **A:** They copy the bits. Every bit pattern is a valid float, so there
  is no value to check.
- **Q:** Why is MATH not emitted here? **A:** A library call cannot be one word. The generator refuses MATH, so the region
  that needs it runs in the interpreter, which calls the same library function.
- **Q:** Why does the generator refuse the new instructions on the x64 target? **A:** The x64 generator refuses them, so a
  region that uses them runs in the interpreter, which gives the same answer.

## Referenced by

[[pudu_vm_jit_tagged]] · [[pudu_vm_plan]] · [[pudu_vm_math]] · [[src/cbits/_MOC]]
