---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_isa.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, isa]
aliases: [VM Instruction Set Header]
---

# VM Instruction Set Header

## Purpose and interface

The base layer of the Pudu bytecode virtual machine. It defines the instruction word, the fault
codes, and checked 64-bit signed integer arithmetic. It has no dependencies beyond the standard C
headers.

An instruction is one 64-bit word:

| Bits | Field |
|---|---|
| 0 to 7 | opcode, 8 bits |
| 8 to 23 | `dst`, a 16-bit register index |
| 24 to 39 | `src1`, a 16-bit register index |
| 40 to 55 | `src2`, a 16-bit register index or a jump target |

The result type `PUDU_VM_OK` is 0; the other fault codes name the failure the engine reports.

## Grill Log

- **Q:** Why pack the instruction into one 64-bit word? **A:** Each instruction is read with a
  single load, and the field positions are fixed.
- **Q:** Why are overflow checks part of the base layer? **A:** Every engine and the JIT need the same
  checked arithmetic, so it is defined once here.

## Referenced by

[[Backend Runtime]]

## Opcodes 72 to 75 (#1360)

The instruction set adds STR_OF (72), STR_SCALARS (73), ARENA_MARK (74), and ARENA_RESET (75). The opcode count is 86 once 76 to 85 are counted. See [[pudu-vm-text]] and [[Eval Vm Tagged Isa]].

## Variant part read (opcode 76)

GET_VARIANT_FIELD (76) is no longer the last opcode. It reads a part of a variant whose parts stand behind its slot. The header comment states that the slot's length word is the tag, so there is no length to check. See [[pudu-vm-core]] and [[Eval Vm Tagged Isa]].

## Whole number from text (opcode 77)

STR_TO_INT (77) reads a whole number from text as an Option. The opcode count is 86 with the nested place opcodes below. See [[pudu-vm-text]] and [[Eval Vm Tagged Isa]].

## Nested place opcodes 78 to 85

| Code | Name | Meaning |
|---|---|---|
| 78 | VIEW_ITEM | reads an element for a read that ends at once, marks unchanged |
| 79 | VIEW_FIELD | reads a field for a read that ends at once, marks unchanged |
| 80 | KEEP_ITEM | reads an element to keep it and clears its mark |
| 81 | KEEP_FIELD | reads a field to keep it and clears its mark |
| 82 | OWN_ITEM | gives an element's storage of its own unless marked, then the register holds it |
| 83 | OWN_FIELD | gives a field's storage of its own unless marked, then the register holds it |
| 84 | PUT_ITEM | stores a register into an element and marks the slot |
| 85 | PUT_FIELD | stores a register into a field and marks the slot |

`PUDU_OP_COUNT` is now 86. The verifier and the dispatch table are sized from it. The handlers are in [[pudu-vm-core]], and
the mark is described in [[pudu-vm-value]]. The planner side is [[Eval Vm Tagged Isa]].
