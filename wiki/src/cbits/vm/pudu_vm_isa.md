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

## Float functions (#1418)

Opcodes 91 to 96 are added, and `PUDU_OP_COUNT` is 97. Two enums name the operands: `pudu_round_t` with five modes, and `pudu_math_t` with 17 functions. See [[pudu_vm_math]].

## Referenced by

[[Backend Runtime]] · [[pudu_vm_math]]

## Opcodes 72 to 75 (#1360)

The instruction set adds STR_OF (72), STR_SCALARS (73), ARENA_MARK (74), and ARENA_RESET (75). The opcode count is 86 once 76 to 85 are counted. See [[pudu_vm_text]] and [[Eval Vm Tagged Isa]].

## Variant part read (opcode 76)

GET_VARIANT_FIELD (76) is no longer the last opcode. It reads a part of a variant whose parts stand behind its slot. The header comment states that the slot's length word is the tag, so there is no length to check. See [[pudu-vm-core]] and [[Eval Vm Tagged Isa]].

## Whole number from text (opcode 77)

STR_TO_INT (77) reads a whole number from text as an Option. The opcode count is 86 with the nested place opcodes below. See [[pudu_vm_text]] and [[Eval Vm Tagged Isa]].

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

## Opcodes 86 to 89 (#1414)

STR_PUT_SIGNED (86), STR_PUT_UNSIGNED (87), STR_PUT_BOOL (88) and STR_PUT_CHARACTER (89) write a scalar's text after a
string, one instruction for each form in the order of the form numbers. The opcode count is 90. The text forms of STR_OF
(72) are 0 signed, 1 unsigned, 2 Bool and 3 character (#1413). See [[pudu_vm_text]] and [[Eval Vm Tagged Isa]].

## Opcode 90 (#1415)

ARRAY_OWN (90) is appended after STR_PUT_CHARACTER (89), and the opcode count is 91. Its second operand is the guard register,
which is zero when the register has no storage of its own. See [[Eval Vm Tagged Isa]] and [[pudu-vm-core]].

Resolved 2026-12-26, refs #1415.

- **Q:** Why append a code rather than reuse ARRAY_COPY (69)? **A:** The codes are the interface with the tagged engine and the
  backends, and an existing code is never reused. Rejected: marking the value itself, because a plain move would copy the mark.

## HALT operands and result kinds (#1416)

In a region of tagged values, `HALT` names the registers the caller reads back. Its `dst` operand is a count: the
registers numbered below it are read back, and `src1` names one more. When `dst` is 0 every register is read back.
Compiled code stores exactly those words into their slots before it returns. The planner that sets these operands is
[[Eval Vm Tagged State]].

Bits 56 to 63 of an instruction word are a named kind, read by the compiled code and ignored by the interpreter. It
says what a value read out of an aggregate is: 1 for a scalar (an integer, a Bool or a character, one payload word) and 2
for a float. 0 means the planner did not name it. `PUDU_DECODE_NAMED` reads the field, and `PUDU_NAMED_SCALAR` and
`PUDU_NAMED_FLOAT` are its two values. The instructions that carry it are GET_FIELD, ARRAY_GET, GET_PAYLOAD,
GET_VARIANT_FIELD, VIEW_ITEM, VIEW_FIELD, KEEP_ITEM and KEEP_FIELD, whose written register is a read from a slot.

Resolved 2026-12-26, refs #1416.

- **Q:** Why put the kind in the instruction? **A:** A payload read needs one word, and the planner knows the kind at the
  read. The field carries that fact to the compiled code, which then loads the payload and not the kind word. The
  interpreter does not read the field.
- **Q:** Why does HALT name the registers it reads back and not all of them? **A:** The caller reads only the results of the
  region, so the other words need not be stored. A count fits in one operand, where a list would not.

