---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_jit_tagged.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
layer: 2
tags: [module, native, vm, jit, arm64]
aliases: [VM JIT Tagged Code]
---

# VM JIT Tagged Code

## Purpose and interface

Layer 2 of the ARM64 generator for tagged regions. It emits the machine code of each instruction of a region and
the region's entry, exits and branch patches. It is included by [[pudu_vm_jit]] after the code buffer and the code
cache, and it uses the slot access of [[pudu_vm_jit_slots]], the register plan of [[pudu_vm_plan]] and the encoders of
[[pudu_vm_a64]].

The entry point is `jit_generate_tagged`. It is called for a region whose code the cache does not hold. It builds
the plan; when the planner refuses the region it returns -1 and the caller runs the region in the engine. Otherwise
it emits the code, writes the code cache entry and calls the region. The code cache key and the refusal table are in
[[pudu_vm_jit]].

Before this file was split out, the tagged generator lived in [[pudu_vm_jit]] and refused any region with an
instruction it did not compile. An instruction without machine code now runs through the interpreter's step, so a
region is refused only when the planner refuses it (see [[pudu_vm_plan]]).

## Region layout

`tag_region` emits the prologue, then each instruction in order, then the exits, then the patches.

- The prologue (`tag_enter`) saves x19 to x28 and x29, x30. It puts the slots in x19, the bound in x20, the fault
  pc output in x21 and the arena in x25, zeroes the turn count in x22, and sets x23 and x24 to the integer and
  float kinds. It reads the arena's base into x26 and loads the hardware registers the plan wants at pc 0.
- An instruction that is the target of a backward branch starts on a 16-byte boundary, padded with NOP words.
- `tag_instruction` returns how many words the instruction stands for. A LOAD_IMM takes two words, and every other
  instruction takes one.
- The exits follow the body. `tag_exits` emits each step block and the join stub; see [[pudu_vm_jit_slots]].
- The patches then give each branch its distance. A patch holds the instruction index, the target and a kind:
  kind 0 is B, 1 is CBZ, 2 is CBNZ, 3 is BL and 4 is B.cond with a condition.

## Code of each instruction

The rows name the code. A row that says step is a call into the interpreter for that instruction, through
`tag_step`; a row that says step on a path is machine code with an exit to the step on one path.

| Instruction | Code |
|---|---|
| HALT | saves the words `plan_returned` names, sets w0 to OK, and runs the epilogue |
| LOAD_IMM | loads the constant of the next word into the payload, with the integer kind |
| MOV | a copy: a float by `fmov`; two slot-resident values by a 16-byte copy; otherwise a word move |
| ADD, SUB, UADD, USUB | checked add and subtract; an overflow exits with the overflow code |
| MUL, UMUL | the low word, then the high word, which must be the sign (signed) or zero (unsigned) |
| DIV, UDIV, REM, UREM | a zero divisor exits; the least word divided by -1 exits for DIV and is answered for REM |
| BIT_AND, BIT_OR, BIT_XOR, BIT_NOT | the logical instructions on the payload words |
| SHL, SHR, USHR | the variable shift instructions; the planner checks the count first |
| NEG | a subtract from zero, which exits on overflow |
| CMP_LT, CMP_LE, CMP_GT, CMP_GE, CMP_EQ, CMP_NE, UCMP_LT, UCMP_LE | a compare, then the answer or the branch |
| NOT | a compare with zero, then the answer or the branch |
| FCMP_LT, FCMP_LE, FCMP_EQ | a float compare, then the answer or the branch |
| FADD, FSUB, FMUL, FDIV, FNEG, FSQRT, FABS | the double precision instruction |
| JZ, JNZ | CBZ or CBNZ on the payload, patched to the target |
| JMP | B, patched to the target |
| LOOP_BACK | a branch to the target; a counted run adds to the turn count and exits when it passes the bound; a watched run reads the stop word and exits when it is zero |
| ARRAY_LEN, STR_LEN, GET_TAG | the length word of the slot |
| GET_PAYLOAD | the payload word of the slot, or the float register |
| GET_FIELD | the field's length check, then the copy into the destination |
| GET_VARIANT_FIELD | the copy of the part, without the length check |
| ARRAY_GET | the item's index check, then the copy |
| SET_FIELD, ARRAY_SET | the check, then the copy of the source into the item |
| VIEW_ITEM, KEEP_ITEM, OWN_ITEM | the item's index check, then the read with the mark rules of [[pudu_vm_jit_slots]] |
| VIEW_FIELD, KEEP_FIELD, OWN_FIELD | the field check, then the same read |
| PUT_ITEM, PUT_FIELD | the source slot is copied, marked sole, and stored into the item |
| ARRAY_PUSH | the push fast path; step on the other paths (RUN_EITHER) |
| ARRAY_OWN | when the guard is zero, a step; when it is nonzero, nothing (RUN_EITHER) |
| STR_EQ | the lengths, then the words of the two texts, eight bytes a turn, then the bytes; the answer is 0 or 1 |
| VARIANT_EQ | the lengths, then the payload words; the answer is 0 or 1 |
| MAKE_VARIANT | the kind word with the tag in its high half, then the payload |
| BYTES_AT | a variant with tag 1 holding the byte, when the index is below the length as an unsigned value; otherwise a variant with tag 0 and payload 0 |
| CHECK_RANGE, WRAP, SHIFT_CHECK | the width checks and the sign or zero extension, with the range codes of the table in the header |
| ARENA_MARK | the arena's used count |
| ARENA_RESET | a step when the mark is below the used count; nothing when they are equal (RUN_EITHER) |
| MAKE_RECORD, MAP_GET, MAP_INSERT, MAP_CONTAINS, MAP_REMOVE, MAP_SIZE, ARRAY_POP, STR_CONCAT, ARRAY_COPY, STR_OF, STR_SCALARS, STR_TO_INT, STR_PUT_SIGNED, STR_PUT_UNSIGNED, STR_PUT_BOOL, STR_PUT_CHARACTER | a step |

Each fault is its own exit: it sets the code, stores the pc and joins the common stub. An index outside an array or a
record exits with the index code without a step. A divide by zero, a shift count out of range and a range check exit
with their own codes.

## Text equality

`tag_text_eq` compares the lengths first. When they match it compares the words of the two texts, eight bytes at a
time while at least eight bytes remain, and then the remaining bytes one at a time. A difference at any step gives
0 and equality gives 1. The result is a 0 or 1 in the destination's payload, stored with the integer first word that
scalar results carry (see [[pudu_vm_jit_slots]]).

## Answers of comparisons

`tag_answer` gives a comparison's answer. When [[pudu_vm_plan]] marks the comparison as joining the branch after
it, the generator emits a B.cond to the branch target and no register is written. For JZ the condition is inverted.
Otherwise the answer is written with CSET into the destination's payload.

## Grill Log

- **Q:** Why does an instruction without machine code call the step, rather than refuse the region? **A:** The step runs
  any instruction that has a code, so a region with one such instruction keeps its other instructions in machine code.
  The refusal table of [[pudu_vm_jit]] then remembers only regions the planner cannot scan.
- **Q:** Why align a loop head to 16 bytes? **A:** The loop's back edge is the hot branch. Starting its target on a
  16-byte boundary keeps the loop body in whole fetch groups. The source states the alignment and records no measurement
  for it.
- **Q:** Why is the integer first word used for scalar results? **A:** The engine tells text from non-text by the first word,
  and for scalars it does not tell the integer, Bool and character kinds apart by it. The generator therefore writes x23
  for every scalar, and [[pudu_vm_jit_slots]] has the same statement.

Resolved 2026-12-26, refs #1416.

## Float functions (#1418)

The header includes [[pudu_vm_jit_real]]. ROUND, INT_TO_FLOAT, FLOAT_TO_INT, FLOAT_BITS and BITS_FLOAT are emitted by `tag_round`, `tag_to_real` and `tag_to_word`. MATH is not emitted, and the x64 generator refuses the new opcodes, so a region that uses them runs in the interpreter.

## Referenced by

[[pudu_vm_jit]] · [[pudu_vm_jit_slots]] · [[pudu_vm_plan]] · [[src/cbits/_MOC]] · [[pudu_vm_jit_real]]
