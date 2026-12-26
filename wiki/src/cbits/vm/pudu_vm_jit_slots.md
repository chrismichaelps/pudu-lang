---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_jit_slots.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
layer: 2
tags: [module, native, vm, jit, arm64]
aliases: [VM JIT Slots]
---

# VM JIT Slots

## Purpose and interface

Layer 2 of the ARM64 generator for tagged regions. It defines how a region that runs as machine code reaches its
values, how it leaves its own code, and how it hands one instruction to the interpreter. The file is included by
[[pudu_vm_jit_tagged]] after the code buffer of [[pudu_vm_jit]]. It depends on the encoders in [[pudu_vm_a64]],
the register plan in [[pudu_vm_plan]], and the arena and value headers ([[pudu_vm_arena]], [[pudu_vm_value]]).

The generator state, `tag_gen_t`, holds the emit buffer, the plan, the start and resume offset of each instruction,
the patch list, the exit list and the current instruction. The exit list holds up to 2048 entries (`TAG_MAX_EXITS`).

## Registers while a region runs

| Register | Holds |
|---|---|
| x0 to x15, d0 to d7, d16 to d23 | the plan's scalars and floats, by hardware number |
| x16, x17, x27, x28, x30, d24 to d26 | scratch for one instruction |
| x19 | the slots of the region |
| x20 | the bound: the step limit for a counted run, or the address of the stop word for a watched run |
| x21 | the address of the fault pc output |
| x22 | the turn count of a counted run |
| x23 | the first word of an integer slot (the integer kind) |
| x24 | the first word of a float slot (the float kind) |
| x25 | the arena |
| x26 | the start of the arena's memory, read from the arena at entry |

The entry point is `pudu_jit_tagged_fn(slots, bound, fault_pc, arena)`, and `tag_enter` puts these values in
place. The callee-saved registers the region uses are saved first and restored by `tag_leave`.

## Slot words

A slot is two words. The first word holds the kind in its low 32 bits and the length in its high 32 bits, with the
sole mark of [[pudu_vm_value]] at bit 31 of the kind. The second word is the payload. A slot is written whole,
first word and payload, whenever it is written, so a store never leaves one word from an earlier value.

`tag_slot` moves both words of a slot to or from two registers. For a slot number below 32 it is one pair
instruction; above that it is two single-word instructions.

`tag_word` gives the register that holds the payload of a scalar: the hardware register when the plan has one,
otherwise a scratch register loaded from the slot. `tag_word_done` stores the payload back when the register is
the slot's, and writes the integer kind into the first word.

`tag_real` and `tag_real_done` do the same for a float, with the float kind in the first word.

## Exits

`tag_exit` records a branch to be patched later. Each exit names one of three outcomes:

| Exit code | Meaning |
|---|---|
| `EXIT_STEP` (-1) | the instruction runs in the interpreter through `tag_step`, and the region resumes after it |
| `EXIT_RETURNED` (-2) | the interpreter reported a return or a fault: its status in w0 is the region's result |
| a fault code, such as `PUDU_VM_INDEX_OOB` | the region stops with that code |

A fault or an interpreter return is joined at one stub after the region's code. The stub stores the instruction's
pc into the fault pc output through x21 and returns. A fault code is put in w0 before the join. The exits of one
instruction that step to the interpreter are placed together, so they share one step.

Branch distances are patched by `tag_point`: 26 bits for B, 14 bits for TBZ, and 19 bits for the others.

## Save and load round a call

A call into the interpreter loses the hardware registers, so the generator writes some of them to their slots
before the call and reads some back after it.

- `tag_save(set, pc)` stores, for each hardware register in `set`, the register that holds it at `pc` into its slot.
  A float is stored with its float kind.
- `tag_load(set, pc)` reads each hardware register in `set` back from its holder's slot.
- `plan_holder` finds the holder: the register whose span covers `pc` and that the hardware register was given in
  [[pudu_vm_plan]].

`tag_step` saves the set `plan_saved` gives, puts the instruction word in x0, the slots in x1 and the arena in x2,
calls `pudu_vm_tagged_step` through x16, exits with the step's status when it is nonzero, and loads the set
`wanted` gives. An instruction the plan marks `RUN_EITHER` is saved as if its writes were kept, since its
writes are not made by the step on the path that does not exit.

`tag_step` is the call made for `RUN_CALL` instructions, for the exits of `RUN_EITHER` instructions, and for an
exit to `EXIT_STEP`.

## Items and fields

`tag_item` leaves the address of an array's item in x17. It reads the index, compares it with the length word and
exits with `PUDU_VM_INDEX_OOB` when the index is not below the length. It then loads the items pointer from the slot
and adds the index times 16. An index outside the length faults in place and does not go to the interpreter.

`tag_field` does the same for a record, comparing the field number with the record's length. Its offset is left to
the instruction that uses it. The check is made for GET_FIELD, VIEW_FIELD and the other field forms, and is omitted
for GET_VARIANT_FIELD, whose length word is the variant's tag.

`tag_from_slot` copies an item or field at x17 into a register or a slot. A float goes to a D register. A scalar
goes to its hardware register alone, since its kind is known from the plan. A slot-resident value is copied through
x27 and x28.

`tag_to_slot` writes a register, or a slot, into an item at x17.

### Sole mark on reads

`tag_inner` handles the three reads of a slot that may be marked sole, as the interpreter's shared helper does.

| Use | Behaviour |
|---|---|
| VIEW | clears the mark in the copy, and the slot is not stored back |
| KEEP | when the mark is set, clears it and stores the header back; then reads |
| OWN | exits to the interpreter when the mark is clear; otherwise clears the mark and reads |

A slot-resident value takes this path. A destination held in a hardware register is read with `tag_from_slot`, which copies
only the payload, and the mark is not tested.

## Push

`tag_push` adds an item to an array in place when the array can take it, and exits to the interpreter otherwise. The
fast path runs when:

- the kind word equals the array kind exactly, so a kind word with the sole mark set takes the interpreter;
- the length is at least 8 and is not a power of two, the lengths for which the interpreter adds in place;
- the items pointer lies inside the arena, which is checked as an offset from the arena base below the arena's capacity.

The item is written at the old length, the length is incremented and written back as a 32-bit word. Any failed test
goes to the interpreter step for ARRAY_PUSH, which makes room.

## Arena fields

The region reads the arena's first three words: `base` at offset 0, `used` at 8 and `cap` at 16. A static assertion
in the header checks the offsets, so a change to the arena layout fails the build of this file.

## Grill Log

- **Q:** Why does a fault the generator detects not go to the interpreter? **A:** The code is set and the region returns
  at once. The interpreter is entered only for an instruction with no machine code path and for the paths the generator
  leaves to it, such as a push into a full array.
- **Q:** Why save and load only some hardware registers round a call? **A:** The save set is the words that are ahead of
  their slots and that the instruction reads, or that are kept after it and not written by it. Other words are not needed
  by the step or by any later instruction, so they are not stored.
- **Q:** Why is the integer kind written for every scalar? **A:** `tag_word_done` and `tag_save` write the integer first
  word (x23) for every scalar. The engine tells text from non-text by that word. For scalars it does not tell the
  integer, Bool and character kinds apart by that word, so the integer first word serves a Bool or character result as
  well. The planner's read-back kinds are in [[Eval Vm Tagged Aggregate]].

Resolved 2026-12-26, refs #1416.

## Referenced by

[[pudu_vm_jit_tagged]] · [[pudu_vm_jit]] · [[pudu_vm_plan]] · [[src/cbits/_MOC]]
