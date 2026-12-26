---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_verify.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, verifier]
aliases: [VM Bytecode Verifier]
---

# VM Bytecode Verifier

## Purpose and interface

The static verifier of the bytecode virtual machine. It checks a code stream before any engine runs
it. It has five checks:

1. the stream is not empty, lies within bounds, and ends with a halt or a return;
2. every opcode is within the maximum opcode value;
3. every load-immediate instruction is followed by its 64-bit immediate word, inside the code;
4. every register operand is less than the register capacity;
5. every branch and call target lands on an instruction boundary, never outside the code and never
   inside an immediate word.

The entry point is `pudu_vm_verify`, which returns a 32-bit status. The header depends only on the
instruction set header.

## Grill Log

- **Q:** Why verify before execution rather than check each instruction as it runs? **A:** A
  malformed target found mid-run would already have changed registers; a verified stream cannot
  reach such a state.
- **Q:** Why must a jump avoid an immediate word? **A:** The immediate word is data, and a jump into
  it would execute the constant as an instruction.

## Float functions (#1418)

The operand checks have a case for ROUND, whose last operand is the rounding mode. See [[pudu_vm_math]].

## Referenced by

[[Backend Runtime]] · [[pudu_vm_math]]

## Text opcodes (#1360)

The verifier admits the four text opcodes, 72 to 75, within the opcode count of 86. See [[pudu-vm-isa]] and [[pudu-vm-text]].

## Variant part read (opcode 76)

The verifier checks the destination and source registers of GET_VARIANT_FIELD with the same bound as GET_FIELD. It checks no part index, since the index is fixed by the plan and the slot holds no count of parts. See [[pudu-vm-isa]].

## Nested place opcodes

The verifier checks the register operands of VIEW_FIELD, KEEP_FIELD and OWN_FIELD as it checks GET_FIELD, and the operands of
PUT_FIELD as it checks SET_FIELD. The item opcodes have no operand check here, since the index is a register read at run time.
The opcode count the verifier bounds against is 86. See [[pudu-vm-isa]].
