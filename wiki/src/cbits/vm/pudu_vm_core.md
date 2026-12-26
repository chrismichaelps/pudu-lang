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

## Float functions (#1418)

The dispatch table has entries for 91 to 96. ROUND and the conversions, and MATH, all call `pudu_vm_math` in [[pudu_vm_math]].

## Referenced by

[[Backend Runtime]] · [[pudu_vm_math]]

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

The dispatch loop handles STR_OF (72), STR_SCALARS (73), ARENA_MARK (74), and ARENA_RESET (75). The generated-code path does not take them. See [[pudu_vm_text]] and [[Eval Vm Tagged Reclaim]].

## Variant part read (opcode 76)

The tagged dispatch table sends GET_VARIANT_FIELD (76) to the extended handler. The handler checks that the source register holds a variant and copies the part at the index in s2. No index bound is checked here, so the plan must give an index within the parts the variant holds. See [[pudu-vm-isa]] and [[Eval Vm Tagged Variant]].

## Map answers and whole numbers from text

`MAP_GET` answers through `pudu_val_option`, which takes the arena. A one-word value is answered in the word. Any other
value is copied to an arena cell of its own, and the answer points at it. An allocation failure returns out of memory.
`MAP_INSERT`, `MAP_CONTAINS` and `MAP_REMOVE` pass the key by pointer, so a text key is read where it lies.

STR_TO_INT (77) calls `pudu_val_whole` on the text. The tagged dispatch table covers opcodes 76 and 77 with the extended
handler. See [[pudu_vm_text]].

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

## Joins to text (#1414)

STR_CONCAT answers the right string as it is when the left string is empty, and otherwise calls `pudu_val_append`
([[pudu_vm_text]]). The STR_PUT instructions (86 to 89) convert the scalar with `pudu_scalar_text` and call
`pudu_val_append` on the text and the converted bytes. The dispatch table has an entry for every opcode up to 89, and
the static assertion on its size is unchanged. See [[Eval Vm Tagged Text]].

Resolved 2026-12-25, refs #1414.

- **Q:** Why does the empty-left check sit in STR_CONCAT and not in the shared helper? **A:** The check returns the right
  register as it is, which needs the register, and the helper writes a string into an output. The STR_PUT instructions
  always write bytes, so they do not take that path.

## Guarded copy (opcode 90, #1415)

ARRAY_OWN (90) is handled in the extended group of the tagged engine. Its handler returns OK at once when the guard, the second
operand, is nonzero. Otherwise it checks that the register is an array or a record, separates it with the routine ARRAY_COPY
uses, and on success stores one in the guard. The dispatch table has an entry for every opcode up to 90, and its size is checked
against the opcode count of 91. See [[Eval Vm Tagged Isa]].

Resolved 2026-12-26, refs #1415.

- **Q:** Why does a nonzero guard return before the kind check? **A:** The guard is set only after a separation of a checked
  register, so the check has already passed for that register. Rejected: a copy at every write.

## Single-instruction step and shared push (#1416)

`pudu_vm_tagged_step(insn, slots, arena)` runs one instruction of a tagged region on the region's slots. Generated code
calls it for each instruction it does not compile, and for an exit to the interpreter. It answers the status of the
instruction as the dispatch loop would. ARRAY_PUSH and MAKE_RECORD are handled in the step itself, and every other
instruction goes to the shared handler `pudu_tagged_extended`.

`pudu_val_push` is the push used by both the dispatch loop (the ARRAY_PUSH label and the extended case) and the step. An
array is extended in place when it lies in the arena, its length is at least 8, and the length is not a power of two.
Otherwise the new storage is an arena block of 8 items, or of twice the length, and the items are copied into it.
Failure answers out of memory, or a bad operation when the register is not an array.

`pudu_vm_exec_tagged` now builds its arena from the buffer it was given before it calls the code. The arena is passed to
`pudu_vm_jit_exec_tagged`, so the generated code and the step share one bump pointer. The generated code is run only
when the planner accepts the region; a refused region runs in the dispatch loop, as before. See [[pudu_vm_jit]] and
[[pudu_vm_jit_slots]].

Resolved 2026-12-26, refs #1416.

- **Q:** Why share `pudu_val_push` and not keep the push in each engine? **A:** The push had two copies, one in the dispatch
  loop and one in the extended handler, and the generated code's slow path needs the same rule. One function keeps the
  three paths to one growth rule.
- **Q:** Why pass the arena to the code? **A:** The code's push and mark read the arena's used count and capacity directly, so
  the arena has to be the same structure the step uses.

