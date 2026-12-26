---
type: module
path: "@root/packages/pudu/v0.1/cbits/vm/pudu_vm_a64.h"
fidelity: Active
domain: "[[Backend Runtime]]"
subsystem: "[[Backend Runtime]]"
layer: 0
tags: [module, native, vm, jit, arm64]
aliases: [VM A64 Encoders]
---

# VM A64 Encoders

## Purpose and interface

Layer 0 of the ARM64 code generator for the tagged engine. It holds one static inline function per
AArch64 instruction form that the generators emit. Each function takes register numbers and immediates
and returns the 32-bit instruction word. The functions do no checking beyond masking an immediate to its
field width; the caller keeps register numbers below 32 and immediates inside the field.

The header depends on the standard integer types only. Its consumers are [[pudu_vm_jit]] (the untagged
generator and the entry points), [[pudu_vm_jit_slots]] (slot access and exits) and [[pudu_vm_jit_tagged]]
(the code of each instruction).

## Encoder groups

| Group | Encoders | Used for |
|---|---|---|
| Moves and constants | `a64_mov_reg`, `a64_movz`, `a64_movk`, `a64_nop` | register copies, 16-bit pieces of a 64-bit constant, alignment padding |
| Integer arithmetic | `a64_adds`, `a64_subs`, `a64_add_imm`, `a64_sub_imm`, `a64_mul`, `a64_smulh`, `a64_umulh`, `a64_sdiv`, `a64_udiv`, `a64_msub` | checked add and subtract, multiply with its high word, divide and remainder |
| Index arithmetic | `a64_add_lsl4` | the address of an item of a slot array, which is 16 bytes wide |
| Logic and shifts | `a64_and`, `a64_orr`, `a64_eor`, `a64_mvn`, `a64_lslv`, `a64_asrv`, `a64_lsrv`, `a64_lsr_imm`, `a64_tst`, `a64_extend_low` | bitwise operators, variable and immediate shifts, width wrap and range checks |
| Compares and flags | `a64_cmp`, `a64_cmp_imm`, `a64_cmp_w_imm`, `a64_cmn_imm1`, `a64_cmp_asr63`, `a64_cset` | comparisons, the high-word test of a signed multiply, answers as 0 or 1 |
| Branches | `a64_b`, `a64_bl`, `a64_b_cond`, `a64_cbz`, `a64_cbnz` | jumps and conditional exits; the distance is supplied as a word count and is patched later |
| Slot addressing from the slot base | `a64_ldr_x_x19_t`, `a64_str_x_x19_t`, `a64_ldr_x_hdr_x19_t`, `a64_str_x_hdr_x19_t`, `a64_ldr_w_len_x19_t`, `a64_ldr_d_x19_t`, `a64_str_d_x19_t` | the payload, first word, length and float word of a slot |
| Addressing from any base | `a64_ldr_x_item_hdr`, `a64_str_x_item_hdr`, `a64_ldr_x_field`, `a64_str_x_field`, `a64_ldr_d_field`, `a64_str_d_field` | the two words of an item of an array or record, and the payload of a field |
| Indexed byte load | `a64_ldrb_index` | one byte of text at a register index |
| Floating point | `a64_fadd`, `a64_fsub`, `a64_fmul`, `a64_fdiv`, `a64_fneg`, `a64_fabs`, `a64_fsqrt`, `a64_fmov`, `a64_fcmp` | double precision values in D registers |
| Pairs | `a64_stp`, `a64_ldp` | both words of a slot in one instruction |
| Generic forms | `a64_three`, `a64_pair` | the three-register and register-pair layouts that the named encoders reuse |
| Sole mark | `a64_clear_sole`, `a64_mark_sole`, `A64_TBZ_SOLE` | clearing, setting and testing bit 31 of a kind word |
| Fixed words | `A64_CBNZ_W0`, `A64_BLR` | a template for a branch on the low word of x0; a register call |

Slot addressing scales the offset by the access width. A header is word `2 * reg` of a slot, a payload is word
`2 * reg + 1`, and the length is the high half of the header, read as a 32-bit word at byte offset `4 * reg + 1`
words. The 12-bit scaled field reaches register numbers up to 2047 for a 64-bit access and up to 1023 for the
length word, which is the largest register number the planner accepts ([[pudu_vm_plan]]).

## Sole mark

Bit 31 of a kind word is the sole mark of [[pudu_vm_value]]. `A64_TBZ_SOLE` is a branch on bit 31 being clear
with its destination left open. `a64_clear_sole` is an AND with the mask that has bit 31 clear, and
`a64_mark_sole` is an OR with bit 31. Both work on the header register, so the mark is changed with one
instruction and no comparison.

## Grill Log

- **Q:** Why are the encoders static inline functions in a header and not a table of words? **A:** Each encoder is a
  few shifts and ORs over its fields, so inlining leaves the generator a straight run of emit calls with the register
  numbers folded in. A table would hold one word per register pair and grow with them.
- **Q:** Why is the sole mark tested with a branch and cleared with an AND on bit 31? **A:** Both are one instruction,
  and a branch on the sign bit needs no compare. The mark is the same bit the value layout defines, so the generated
  code and the interpreter read the same word.
- **Q:** Why does the header not check register numbers? **A:** The generator takes its numbers from the planner, which
  has already bounded them, so a second check at each emit would repeat that bound on every instruction.

Resolved 2026-12-26, refs #1416.

## Float functions (#1418)

Four encoders are added: `a64_scvtf` and `a64_fcvtzs` for the conversions, and `a64_fmov_to_word` and `a64_fmov_to_real` for the bit views. They are used by [[pudu_vm_jit_real]].

## Referenced by

[[pudu_vm_jit_slots]] · [[pudu_vm_jit_tagged]] · [[pudu_vm_jit]] · [[src/cbits/_MOC]] · [[pudu_vm_jit_real]]
