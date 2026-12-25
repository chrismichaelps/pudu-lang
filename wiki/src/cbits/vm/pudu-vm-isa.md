---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_isa.h"
fidelity: Active
tags: [module, runtime, performance, vm, native]
aliases: [Pudu VM Isa]
---

# Pudu VM Isa

## Purpose and interface

Opcode numbers, fault codes, and the checked 64-bit arithmetic used by the tagged VM. The header is the
C side of [[Eval Vm Tagged Isa]]; the numbers must match. Codes 0 to 50 are unchanged; codes 51 to 66 and
faults 13 to 15 are added in #1212.

## Opcodes added in #1212

| Code | Name | Operands | Meaning |
|---|---|---|---|
| 51 | CHECK_RANGE | dst reg, s1 range code | fault RANGE when the value is outside the width's bounds |
| 52 | WRAP | dst, s1 src, s2 range code | sign-extend or mask to the width |
| 53 | SHIFT_CHECK | dst unsigned flag, s1 count, s2 width | fault SHIFT_NEGATIVE or SHIFT_WIDE |
| 54 | UADD | dst, s1, s2 | 64-bit unsigned checked addition |
| 55 | USUB | dst, s1, s2 | 64-bit unsigned checked subtraction |
| 56 | UMUL | dst, s1, s2 | 64-bit unsigned checked multiplication |
| 57 | UDIV | dst, s1, s2 | 64-bit unsigned division |
| 58 | UREM | dst, s1, s2 | 64-bit unsigned remainder |
| 59 | UCMP_LT | dst, s1, s2 | unsigned less than |
| 60 | UCMP_LE | dst, s1, s2 | unsigned less or equal |
| 61 | USHR | dst, s1, s2 | logical right shift |
| 62 | MAP_GET | dst, s1 map, s2 key | `Some(value)` or `None` |
| 63 | MAP_INSERT | dst map (in place), s1 key, s2 value | insert or replace |
| 64 | MAP_CONTAINS | dst, s1 map, s2 key | Bool |
| 65 | MAP_REMOVE | dst map (in place), s1 key | remove when present |
| 66 | MAP_SIZE | dst, s1 map | Int |

## Range codes

| Code | Integer kind |
|---|---|
| 0 | Int8 |
| 1 | Int16 |
| 2 | Int32 |
| 3 | UInt8 |
| 4 | UInt16 |
| 5 | UInt32 |

## Fault codes added in #1212

| Code | Name | Raised by |
|---|---|---|
| 13 | RANGE | CHECK_RANGE |
| 14 | SHIFT_NEGATIVE | SHIFT_CHECK |
| 15 | SHIFT_WIDE | SHIFT_CHECK |

## Checked arithmetic

The 64-bit unsigned opcodes detect overflow and division by zero and report them as faults, so the
region reports the evaluator's diagnostic. Widths below 64 bits use the signed or unsigned 64-bit operation
followed by CHECK_RANGE, because a result from a narrower width cannot overflow 64 bits.

## Invariants

- A code is never reused. New opcodes are appended.
- The numeric values match [[Eval Vm Tagged Isa]] exactly.

## Dependencies and consumers

Included by [[pudu-vm-core]], [[pudu-vm-jit]], and [[pudu-vm-value]]. Read by [[Eval Vm Tagged Isa]] through
the generated constants.

## Resolved Grill Log

Resolved 2026-12-14, refs #1212. The rationale for one 64-bit operation plus a range check is recorded in
[[Eval Vm Tagged Arith]].

## Referenced by

[[cbits/_MOC]] · [[pudu-vm-core]] · [[pudu-vm-jit]] · [[VM-COVERAGE]]

## ARRAY_POP (#1212)

`PUDU_OP_ARRAY_POP` is code 67. `PUDU_OP_COUNT` is now 68, and the dispatch table has one more entry, for the
new opcode. The verifier bound follows from the count. Its semantics match the tagged plan's opcode in
[[Eval Vm Tagged Isa]].

## STR_CONCAT (#1212)

`PUDU_OP_STR_CONCAT` is code 68. `PUDU_OP_COUNT` is now 69. It joins two strings and is listed among the
allocating opcodes, because it may write new bytes into the region's arena. The handler is described in
[[pudu-vm-core]], and the arena rules in [[pudu-vm-arena]].

## ARRAY_COPY (#1216)

`PUDU_OP_ARRAY_COPY` is code 69. `PUDU_OP_COUNT` is now 70. It copies the items of an array register into the
arena, with capacity 8 or the next power of two at or above the length. The handler is described in
[[pudu-vm-core]]. Both JITs decline a chunk that contains it.

Resolved 2026-12-15, refs #1216. The opcode is appended, so no earlier code moves.

## BYTES_AT and VARIANT_EQ (#1354)

| Code | Name | Operands | Meaning |
|---|---|---|---|
| 70 | BYTES_AT | dst, s1 bytes, s2 index | the byte at the index as an Option of UInt8; tag 0 when the index is below zero or at or past the length |
| 71 | VARIANT_EQ | dst, s1, s2 | Bool, true when the two variants have one tag and one payload word |

`PUDU_OP_BYTES_AT` is code 70 and `PUDU_OP_VARIANT_EQ` is code 71. `PUDU_OP_COUNT` is now 72. Neither opcode
allocates. The handlers are described in [[pudu_vm_core]], and the ARM64 generator in [[pudu_vm_jit]].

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
