---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_core.c"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
tags: [module, native, vm, engine]
aliases: [VM Core Engines]
---

# VM Core Engines

## Purpose and interface

The two interpreters of the Pudu bytecode virtual machine. Dispatch uses computed gotos where the
compiler supports them.

- `pudu_vm_exec` runs unboxed 64-bit integer registers. It handles loops, ranges, bitwise and shift
  operations, and checked 64-bit arithmetic.
- `pudu_vm_exec_tagged` runs the full language. Its values are tagged; it supports arena allocation,
  call frames, floating point, arrays, flat records and zero-copy strings.

A recursive call engine for pure integer functions uses a direct frame pointer and a memo table
that is local to each thread. Each memo entry carries a generation stamp, so a new run invalidates
the whole table without clearing it.

The file depends on the instruction set, arena, value, operations and frame headers.

## Grill Log

- **Q:** Why two engines? **A:** The unboxed engine handles integer loops with no tag checks, and
  the tagged engine handles everything else; a program uses whichever its code needs.
- **Q:** Why does the memo table use a generation stamp? **A:** A stamp change invalidates every
  entry at once, which is cheaper than clearing the table between runs.

## Referenced by

[[Backend Runtime]]

## BYTES_AT and VARIANT_EQ (#1354)

Opcodes 70 and 71 run in the shared tagged dispatch, with a label in the computed-goto table and a case in the
extended switch. BYTES_AT compares the index against the length as an unsigned value, so a negative index yields
the None variant. VARIANT_EQ compares the tag and the payload word. See [[pudu-vm-isa]] for the codes.

## Engine entries: limit and running (#1325)

Every engine entry takes `limit` and `running`. `limit` is the number of back edges and calls the run may take;
a negative value means no count. `running` is a word the caller sets to 0 to stop the run, or NULL for a run that
cannot be stopped. When the count is spent, or `running` reads 0 at a back edge or a call, the run ends with
fault 7. The evaluator reaches the entries through [[Eval Vm Engine]]. The JIT modes that read `running` are
described in [[pudu-vm-jit]].

Resolved 2026-12-24, refs #1325.

- **Q:** Why check the stop word only at back edges and calls? **A:** Every unbounded run passes through one of
  them, and a straight-line region has no point at which stopping it would matter.

## Text opcodes (#1360)

The dispatch loop handles STR_OF (72), STR_SCALARS (73), ARENA_MARK (74), and ARENA_RESET (75). The generated-code path does not take them. See [[pudu-vm-text]] and [[Eval Vm Tagged Reclaim]].

## Variant part read (opcode 76)

The tagged dispatch table sends GET_VARIANT_FIELD (76) to the extended handler. The handler checks that the source register holds a variant and copies the part at the index in s2. No index bound is checked here, so the plan must give an index within the parts the variant holds. See [[pudu-vm-isa]] and [[Eval Vm Tagged Variant]].

## Map answers and whole numbers from text

`MAP_GET` answers through `pudu_val_option`, which takes the arena. A one-word value is answered in the word. Any other
value is copied to an arena cell of its own, and the answer points at it. An allocation failure returns out of memory.
`MAP_INSERT`, `MAP_CONTAINS` and `MAP_REMOVE` pass the key by pointer, so a text key is read where it lies.

STR_TO_INT (77) calls `pudu_val_whole` on the text. The tagged dispatch table covers opcodes 76 and 77 with the extended
handler. See [[pudu-vm-text]].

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
