---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_core.c"
fidelity: Active
tags: [module, runtime, performance, vm, native]
aliases: [Pudu VM Core]
---

# Pudu VM Core

## Purpose and interface

The computed-goto interpreters of the VM: the integer engine, the tagged engine behind
`pudu_vm_exec_tagged`, and the call bytecode. Each dispatches through a label table indexed by opcode.
Changed in #1212.

## Engines

| Engine | Runs | Entry |
|---|---|---|
| integer | unboxed 64-bit register regions | integer exec |
| tagged | 16-byte register regions with kinds | `pudu_vm_exec_tagged` |
| call | inlined call bytecode inside a region | called from the tagged engine |

The tagged engine first offers a region to the ARM64 JIT in [[pudu-vm-jit]]. When the JIT declines, the
engine runs the region itself. Non-ARM64 targets always use the engine.

## Status

The opcodes 51 to 66 and faults 13 to 15 are specified in [[pudu-vm-isa]] and described in
[[Eval Vm Tagged Isa]]. Their handlers are not yet in this file: implementing them here is the next action
in [[handoffs/2026-12-14-vm-coverage]]. Until those handlers land, no region may emit the new opcodes.

## Planned handlers

| Opcodes | Handler behavior |
|---|---|
| CHECK_RANGE, WRAP | compare or extend the value to the width named by the range code |
| SHIFT_CHECK | fault on a negative count or a count at or above the width, then shift |
| UADD to UREM | 64-bit unsigned checked arithmetic, fault on overflow or division by zero |
| UCMP_LT, UCMP_LE, USHR | unsigned compare and logical shift |
| MAP_GET to MAP_SIZE | operate on `pudu_map_t` through [[pudu-vm-map]] |

## Invariants

- The label table has one entry per opcode, so an unknown opcode is a fault, not a jump to garbage.
- The arena is never moved during a run, because registers point into it.

## Dependencies and consumers

Includes [[pudu-vm-isa]], [[pudu-vm-value]], [[pudu-vm-map]], and [[pudu-vm-arena]]. Called by
[[Eval Vm Tagged Run]] through `pudu_vm_exec_tagged`.

## Resolved Grill Log

Resolved 2026-12-14, refs #1212.

No design Grill Log entry is specific to this file. The unsigned opcode split is explained in
[[Eval Vm Tagged Arith]].

## Referenced by

[[cbits/_MOC]] · [[Eval Vm Tagged Run]] · [[pudu-vm-isa]] · [[pudu-vm-jit]] · [[VM-COVERAGE]]

## ARRAY_POP handler (#1212)

`PUDU_OP_ARRAY_POP` runs in the extended handler, beside the map opcodes. It requires an array register and
drops the last item in place; an empty array stays empty. The dispatch table is one entry longer, sized by
`PUDU_OP_COUNT`. See [[pudu-vm-isa]].

## STR_CONCAT handler (#1212)

`PUDU_OP_STR_CONCAT` (68) joins two string registers into the destination. When the left string ends at the
arena's top, the right bytes are appended in place through `pudu_arena_extend`, and the result shares the left
bytes. Otherwise both strings are copied into new bytes from `pudu_arena_bytes`. A join longer than the 32-bit
length reports out of memory, and so does a region whose arena has no room; that region runs again with the
arena grown eightfold (#1363). See [[pudu-vm-arena]] and [[pudu-vm-isa]].

## CALL window check (#1212)

The tagged CALL handler, `t_call`, and the CALL case of the extended handler both check the whole callee window
before they push a frame. Every frame of a function region is `stride` registers wide, so the callee's window
is `base + 2 × stride` registers long. The check is `base + stride + stride > val_cap` in the tagged handler, and
the same test in the extended handler with its own base. A window that would pass the registers given returns
`PUDU_VM_STACK_OVERFLOW` (8) and sets the fault pc, with no frame pushed. The run then reports code 8, which
[[Eval Vm Tagged Run]] reads as a want of frames.

Resolved 2026-12-15, refs #1212: the check is made on the whole window, not only on its first register, so a
callee cannot write past the registers the run was given. The earlier test passed a call whose window started
inside the registers and ran past them.

## ARRAY_COPY handler (#1216)

`PUDU_OP_ARRAY_COPY` runs in the extended handler. It copies the items of its array register into the arena, so
the register no longer shares storage with another name. The copy's capacity is 8, or the next power of two at or
above the length, matching how `PUDU_OP_ARRAY_PUSH` grows an arena array. The JIT backends decline a chunk that
contains the opcode, as they do for other extended opcodes. See [[pudu-vm-isa]] and [[Eval Vm Tagged Aggregate]].

Resolved 2026-12-15, refs #1216: the capacity follows the push growth rule so that a push after the copy stays
inside the copy's storage.

## BYTES_AT and VARIANT_EQ handlers (#1354)

`PUDU_OP_BYTES_AT` (70) reads the index as an unsigned value, so an index below zero fails the same single
comparison as an index at or past the length. A failing index writes a variant with tag 0 and a zero payload word;
a passing index writes tag 1 and the byte. Both handlers are direct labels in the computed-goto table and cases in
the extended switch.

`PUDU_OP_VARIANT_EQ` (71) compares the tag and the payload word of its two operands and writes a Bool. It is exact
only for payloads whose equality is the bit pattern, which the planner guarantees by leaving floats to the evaluator.
A payload word of a variant that holds nothing is always zero, so the comparison needs no kind.

## Engine entries: limit and running (#1325)

Every engine entry takes two more arguments:

| Argument | Meaning |
|---|---|
| `limit` | back edges and calls the run may take; negative for no count |
| `running` | a word the caller sets to 0 to stop the run, or NULL for a run that cannot be stopped |

When the count is spent, or `running` reads 0 at a back edge or a call, the run ends with fault 7. The
evaluator reaches the entries only through [[Eval Vm Engine]], which chooses the values. The JIT modes that
read `running` are described in [[pudu-vm-jit]].

## Nested place handlers

VIEW_ITEM, KEEP_ITEM and OWN_ITEM check the index against the array's length, then read the slot through one shared
helper. The helper copies the slot into the destination, clears the mark for a keep, and for an own first separates the
storage of an unmarked slot and marks the slot. VIEW_FIELD, KEEP_FIELD and OWN_FIELD do the same with the field position
as the index. PUT_ITEM and PUT_FIELD store the source register into the slot and mark it.

ARRAY_COPY now handles a record as well as an array. Both use one separation routine. The routine gives the array or
record storage of its own, and clears the mark of each item in both copies, because each item's storage is then reached
from two slots. A record keeps its length as its capacity, since a record does not grow.

Resolved 2026-12-25. Separation clears the marks in both copies, not only the copy: the original slot's items are still
reached from the register that keeps the old storage, so a mark left there would let a write through one copy reach the
other.
