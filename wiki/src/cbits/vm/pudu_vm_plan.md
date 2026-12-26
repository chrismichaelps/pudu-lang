---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_plan.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
layer: 1
tags: [module, native, vm, jit, arm64, plan]
aliases: [VM Register Plan]
---

# VM Register Plan

## Purpose and interface

Layer 1 of the ARM64 generator for tagged regions. For one region of tagged instructions it decides which
registers stand in hardware while the region runs, and it records, at each instruction, which hardware words
are ahead of their slots and which are needed later. The header holds the constant table that says how each
opcode uses its operands, and the functions that fill a plan from a region's code.

The plan is filled by `plan_region`, which returns 0 when the region cannot run as machine code. Its consumers
are [[pudu_vm_jit_slots]] (save and load, holders) and [[pudu_vm_jit_tagged]] (the code of each instruction).
The header depends on the instruction set header [[pudu_vm_isa]].

Limits: the scan accepts at most 1022 words (`PLAN_MAX_CODE` is 1024, and the scan stops one short of it), and
register numbers stay below 1024 (`PLAN_MAX_REGS`). A region outside these limits is refused.

## Operand uses and run kinds

Each opcode has a row in `plan_ops`, a constant table indexed by opcode with one entry for each of the
`PUDU_OP_COUNT` codes. A row holds how the instruction runs and the use of its destination, first source and
second source.

A use says what the instruction needs of the register:

| Use | Meaning |
|---|---|
| `READ_SCALAR`, `READ_FLOAT` | the payload word alone is read, as an integer, Bool or character word, or as a float |
| `READ_WHOLE` | the slot is read, kind and length included |
| `READ_ANY` | the register is read without a kind |
| `WRITE_SCALAR`, `WRITE_FLOAT`, `WRITE_WHOLE` | the register is written with that kind |
| `WRITE_COPY` | the register takes the kind of what it copies |
| `WRITE_NAMED` | the write's kind is in the instruction (bits 56 to 63) |
| `CHANGE_SCALAR`, `CHANGE_WHOLE` | the register is read and written in place |

A run kind says where the instruction executes:

| Run kind | Meaning | Opcodes |
|---|---|---|
| `RUN_CODE` | machine code only | every opcode not listed below |
| `RUN_CALL` | a call into the interpreter's step for that instruction | MAKE_RECORD, MAP_GET, MAP_INSERT, MAP_CONTAINS, MAP_REMOVE, MAP_SIZE, ARRAY_POP, STR_CONCAT, ARRAY_COPY, STR_OF, STR_SCALARS, STR_TO_INT, STR_PUT_SIGNED, STR_PUT_UNSIGNED, STR_PUT_BOOL, STR_PUT_CHARACTER |
| `RUN_EITHER` | machine code, which calls the step only on a path it does not take itself | ARRAY_PUSH, ARENA_RESET, OWN_ITEM, OWN_FIELD, ARRAY_OWN |
| `RUN_NOT` | not compiled; a region holding one is refused | CALL, TAILCALL, RET, and any code outside the table |

The table has no `RUN_NOT` entry for any other opcode, so a region without a call, tail call or return is accepted.
A region with one is refused here, and the engine runs it.

## Value spans

`plan_spans` gives each register a span, the first and last instruction where its value matters. A register
starts at its first write (or at 0 when its first use is a read, because it came with the region). It ends at its
last use. Registers the caller reads back, described below, span from 0 to the last instruction.

A loop widens the spans of the registers it uses. `plan_loop_spans` runs over each backward branch until nothing
changes: a register read in the loop, or written in it and used after it, spans from the loop head to the
branch. A register written first on every turn and used only inside the loop keeps its own short span.

## Homes in hardware

`plan_homes` gives hardware registers to the scalars and floats that the code uses. A register is a candidate
only when every instruction that tells its kind agrees on one: `HOLDS_SCALAR` alone, or `HOLDS_FLOAT` alone.
A register with two kinds, or with a whole-slot use, stays in its slot.

Numbers 0 to 15 (`PLAN_WORDS`) are the integer registers, and 16 to 31 (`PLAN_HARDWARE`) are the float
registers. A float goes only to the second group.

Two scalars share a hardware register only when their spans never meet: `plan_home` walks the registers already
on a hardware register and rejects one whose span overlaps. The register gets the first free number.

The candidates are taken in order of weight. A use weighs `8` to the power of its loop depth, the depth being
the count of enclosing loops, capped at 6, so a use in a loop nested two deep weighs 64 times a use outside any
loop. The heaviest candidate is placed first. Any candidate that finds no free number stays in its slot.

A value of `read_back` marks each hardware register whose word the caller reads at the end. See the next
section.

## Read back at the end

A `HALT` instruction names the registers the caller reads back. Its `dst` operand is a count, and the registers
numbered below it are read back, together with the register named by `src1`. When `dst` is 0 every register counts. `plan_spans` sets
`is_read_back` for each register the code writes and that the operands select. Those registers span to the end,
so the region keeps them until its last instruction.

## Ahead and wanted

Two sets are kept per instruction as bit masks over the hardware numbers 0 to 31.

- `ahead` holds the hardware registers whose word is newer than their slot where the instruction begins, on
  some path that reaches it. A call into the interpreter, which writes slots, clears the set after it. An
  unconditional jump or a loop back edge clears the set on the fall-through path.
- `wanted` holds the hardware registers whose word is read, or stored at the end, before it is written, from the
  instruction on. For a call it holds the words the step needs saved.
- `kept` is the same as `wanted` for a register whose slot must agree with the word at the end, ignoring writes
  that come first.

`plan_saved` gives the words put in their slots before a call: those `ahead` that the instruction reads, plus
those kept after it that it does not write. `plan_returned` gives the words put in their slots at `HALT`: those
`ahead` that are read back.

A comparison whose answer feeds only the branch after it is marked by `plan_joins`. Its answer is never placed in
a register, and the branch reads the flags.

## Filling a plan

`plan_region` runs five steps in order and stops at a refusal.

| Step | Function | What it fixes |
|---|---|---|
| Scan | `plan_scan` | the length, the jump targets, the holds of each register, and the refusals |
| Copies | `plan_copies` | a MOV makes both its registers hold the union of their kinds |
| Spans | `plan_spans` | the first and last instruction of each register, and the read-back set |
| Homes | `plan_homes` | the hardware register of each scalar and float |
| Ahead, then wanted | `plan_ahead`, `plan_wanted` | the sets above, iterated until they hold |

`plan_scan` refuses a region when it finds a `RUN_NOT` opcode, a register number of 1024 or more, a field number of
2047 or more (`PLAN_MAX_FIELDS`), a jump target
past the end, a range code outside its table, or a shift count above 64.

## Field reach

A GET_FIELD, GET_VARIANT_FIELD, VIEW_FIELD, KEEP_FIELD or OWN_FIELD names its field in `src2`, and SET_FIELD or
PUT_FIELD names it in `src1`. `plan_field` reads that number, and a region naming field 2047 or later is refused. A load
reaches a slot through a 12-bit scaled offset in [[pudu_vm_a64]], and the field's slot is counted from the record's
start with its own count included, so 2047 is the farthest slot one load can name. A region past that falls back to the
engine. A property in [[Test Eval Machine Code]] reads and writes the last field of records from 2045 to 2500 fields.

## Grill Log

- **Q:** Why do two scalars share a hardware register only when their spans never meet? **A:** A span is the interval in
  which a value matters. Two spans that do not meet can take one register without either value being overwritten while
  it is still wanted. The per-register interval is a single pair of numbers, where per-point liveness would need a set
  at each instruction.
- **Q:** Why 16 integer registers and 16 floats? **A:** The header fixes both counts as constants, and the source gives no
  other reason for the number.
- **Q:** Why weight a use by the depth of its loop? **A:** A use inside a loop runs once per turn of that loop, so keeping
  its register in hardware saves the most there. The factor of 8 per level makes the uses in an inner loop outweigh the
  uses outside it.

- **Q:** Why refuse a field past 2047 rather than split the load? **A:** One load reaches the slot only through its 12-bit
  offset, and the generator emits one load per field access. Splitting it would add an address computation to every
  field access in the region. The planner refuses instead, and the engine runs the region.

Resolved 2026-12-26, refs #1416.

## Float functions (#1418)

Rows for 91 to 96: ROUND reads and writes a float; INT_TO_FLOAT and BITS_FLOAT write a float from a scalar; FLOAT_TO_INT and FLOAT_BITS write a scalar from a float; MATH is a call into the interpreter, reads two floats and writes one. A ROUND whose mode is `PUDU_ROUND_COUNT` or more refuses the region. The machine code generator refuses MATH, so a region that holds it runs in the interpreter.

## Referenced by

[[pudu_vm_jit_slots]] · [[pudu_vm_jit_tagged]] · [[pudu_vm_jit]] · [[src/cbits/_MOC]] · [[pudu_vm_jit_real]] · [[pudu_vm_math]]
