/*
 * Layer 2: pudu_vm_jit_slots.h — The registers and slots of a tagged region
 * that runs as machine code: how a value is reached, stored and saved, and how
 * the region leaves its own code.
 *
 * Included by pudu_vm_jit_tagged.h, after the buffer of pudu_vm_jit.c.
 *
 * Hardware registers while a region runs:
 *   x0..x15, d0..d7, d16..d23   the plan's scalars
 *   x16, x17, x27, x28, x30, d24..d26   scratch
 *   x19 slots, x20 bound, x21 fault pc, x22 turns
 *   x23, x24   the first word of a scalar's and of a float's slot
 *   x25 arena, x26 where the arena's memory starts
 *
 * A slot is written whole, first word and payload, whenever it is written.
 * Faults and calls into the interpreter stand after the region's own code.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h, pudu_vm_a64.h), Layer 1 (pudu_vm_plan.h, pudu_vm_arena.h, pudu_vm_value.h).
 */

#ifndef PUDU_VM_JIT_SLOTS_H
#define PUDU_VM_JIT_SLOTS_H

#include "pudu_vm_arena.h"
#include "pudu_vm_plan.h"
#include "pudu_vm_value.h"

/* One instruction run by the interpreter on the region's slots. */
extern int32_t pudu_vm_tagged_step(uint64_t insn, pudu_val_t *slots, pudu_arena_t *arena);

typedef int32_t (*pudu_jit_tagged_fn)(void *slots, int64_t bound, int32_t *fault_pc, void *arena);

#define TAG_MAX_EXITS 2048U

/* Conditions of B.cond. */
enum { IS_EQ = 0x0, IS_NE = 0x1, IS_HS = 0x2, IS_LO = 0x3, IS_VS = 0x6, IS_LS = 0x9, IS_GE = 0xA, IS_LT = 0xB, IS_GT = 0xC, IS_LE = 0xD };

/* What follows a branch out of a region's own code: the step for `pc`, or its end with `code`. */
enum { EXIT_STEP = -1, EXIT_RETURNED = -2 };

typedef struct {
  uint32_t at;    /* the branch */
  uint32_t word;  /* its encoding with no distance in it */
  int32_t  code;
  uint16_t pc;
} tag_exit_t;

typedef struct {
  jit_emit_t  e;
  plan_t      plan;
  uint32_t    starts[JIT_MAX_BC];
  uint32_t    resumes[JIT_MAX_BC];
  jit_patch_t patches[JIT_MAX_BC];
  uint32_t    patch_count;
  tag_exit_t  exits[TAG_MAX_EXITS];
  uint32_t    exit_count;
  uint32_t    pc;
} tag_gen_t;

static inline void tag_op(tag_gen_t *g, uint32_t word) { emit32(&g->e, word); }

static void tag_exit(tag_gen_t *g, uint32_t branch, int32_t code) {
  if (g->exit_count >= TAG_MAX_EXITS) { g->e.oom = 1; return; }
  g->exits[g->exit_count++] = (tag_exit_t){ g->e.len, branch, code, (uint16_t)g->pc };
  tag_op(g, 0);
}
static inline void tag_exit_if(tag_gen_t *g, uint8_t cond, int32_t code) { tag_exit(g, 0x54000000U | cond, code); }
static inline void tag_exit_zero(tag_gen_t *g, uint8_t reg, int32_t code) { tag_exit(g, 0xB4000000U | reg, code); }
static inline void tag_exit_nonzero(tag_gen_t *g, uint8_t reg, int32_t code) { tag_exit(g, 0xB5000000U | reg, code); }

/* Points a branch at `target`: 26 bits of distance for B, 14 for TBZ, 19 for the rest. */
static void tag_point(tag_gen_t *g, uint32_t at, uint32_t word, uint32_t target) {
  int32_t far = (int32_t)target - (int32_t)at;
  if (g->e.oom) return;
  if ((word & 0x7C000000U) == 0x14000000U) g->e.buf[at] = word | ((uint32_t)far & 0x3FFFFFFU);
  else if ((word & 0x7E000000U) == 0x36000000U) g->e.buf[at] = word | (((uint32_t)far & 0x3FFFU) << 5);
  else g->e.buf[at] = word | (((uint32_t)far & 0x7FFFFU) << 5);
}

static inline uint8_t tag_float_reg(uint8_t home) { return hw_dreg((uint16_t)(home - PLAN_WORDS)); }
static inline int tag_in_slot(const tag_gen_t *g, uint16_t reg) { return g->plan.home[reg] == PLAN_IN_SLOT; }
static inline int tag_in_float(const tag_gen_t *g, uint16_t reg) { return !tag_in_slot(g, reg) && g->plan.home[reg] >= PLAN_WORDS; }

/* A slot's two words, from or to registers. */
static void tag_slot(tag_gen_t *g, int store, uint8_t first, uint8_t second, uint16_t reg) {
  if (reg < 32U) { tag_op(g, store ? a64_stp(first, second, 19, reg * 2U) : a64_ldp(first, second, 19, reg * 2U)); return; }
  tag_op(g, store ? a64_str_x_hdr_x19_t(first, reg) : a64_ldr_x_hdr_x19_t(first, reg));
  tag_op(g, store ? a64_str_x_x19_t(second, reg) : a64_ldr_x_x19_t(second, reg));
}

static uint8_t tag_word(tag_gen_t *g, uint16_t reg, uint8_t scratch) {
  if (!tag_in_slot(g, reg)) return g->plan.home[reg];
  tag_op(g, a64_ldr_x_x19_t(scratch, reg));
  return scratch;
}
static inline uint8_t tag_word_out(const tag_gen_t *g, uint16_t reg, uint8_t scratch) {
  return tag_in_slot(g, reg) ? scratch : g->plan.home[reg];
}
static inline void tag_word_done(tag_gen_t *g, uint16_t reg, uint8_t from) {
  if (tag_in_slot(g, reg)) tag_slot(g, 1, 23, from, reg);
}

static uint8_t tag_real(tag_gen_t *g, uint16_t reg, uint8_t scratch) {
  if (!tag_in_slot(g, reg)) return tag_float_reg(g->plan.home[reg]);
  tag_op(g, a64_ldr_d_x19_t(scratch, reg));
  return scratch;
}
static inline uint8_t tag_real_out(const tag_gen_t *g, uint16_t reg, uint8_t scratch) {
  return tag_in_slot(g, reg) ? scratch : tag_float_reg(g->plan.home[reg]);
}
static inline void tag_real_done(tag_gen_t *g, uint16_t reg, uint8_t from) {
  if (!tag_in_slot(g, reg)) return;
  tag_op(g, a64_str_x_hdr_x19_t(24, reg));
  tag_op(g, a64_str_d_x19_t(from, reg));
}

/* Between hardware registers and the slots of what they hold at `pc`. */
static void tag_save(tag_gen_t *g, uint32_t set, uint32_t pc) {
  for (uint8_t hw = 0; hw < PLAN_HARDWARE; hw++) {
    uint16_t reg = (set & (1U << hw)) ? plan_holder(&g->plan, hw, pc) : PLAN_NOWHERE;
    if (reg == PLAN_NOWHERE) continue;
    if (hw < PLAN_WORDS) { tag_slot(g, 1, 23, hw, reg); continue; }
    tag_op(g, a64_str_x_hdr_x19_t(24, reg));
    tag_op(g, a64_str_d_x19_t(tag_float_reg(hw), reg));
  }
}

static void tag_load(tag_gen_t *g, uint32_t set, uint32_t pc) {
  for (uint8_t hw = 0; hw < PLAN_HARDWARE; hw++) {
    uint16_t reg = (set & (1U << hw)) ? plan_holder(&g->plan, hw, pc) : PLAN_NOWHERE;
    if (reg == PLAN_NOWHERE) continue;
    tag_op(g, hw < PLAN_WORDS ? a64_ldr_x_x19_t(hw, reg) : a64_ldr_d_x19_t(tag_float_reg(hw), reg));
  }
}

/* The interpreter's own code for one instruction, with what it reads put in
   the slots first and what is read later taken back from them. */
static void tag_step(tag_gen_t *g, const uint64_t *code, uint32_t pc) {
  uint32_t reads, writes, wanted, kept;
  plan_touches(&g->plan, code[pc], &reads, &writes);
  plan_after(&g->plan, code, pc, &wanted, &kept);
  if (plan_ops[PUDU_DECODE_OP(code[pc])].run == RUN_EITHER) kept = wanted | writes, writes = 0U;
  tag_save(g, plan_saved(&g->plan, pc, reads, writes, kept), pc);
  emit_mov_imm64(&g->e, 0, code[pc]);
  tag_op(g, a64_mov_reg(1, 19));
  tag_op(g, a64_mov_reg(2, 25));
  emit_mov_imm64(&g->e, 16, (uint64_t)(uintptr_t)&pudu_vm_tagged_step);
  tag_op(g, A64_BLR | (16U << 5));
  tag_exit(g, A64_CBNZ_W0, EXIT_RETURNED);
  tag_load(g, wanted, pc);
}

/* Leaves the address of an array's item in x17; faults outside the array. */
static void tag_item(tag_gen_t *g, uint16_t array, uint16_t index) {
  uint8_t at = tag_word(g, index, 16);
  tag_op(g, a64_ldr_w_len_x19_t(17, array));
  tag_op(g, a64_cmp(at, 17));
  tag_exit_if(g, IS_HS, PUDU_VM_INDEX_OOB);
  tag_op(g, a64_ldr_x_x19_t(17, array));
  tag_op(g, a64_add_lsl4(17, 17, at));
}

/* The same for a field, whose offset is left to the instruction that uses it. */
static void tag_field(tag_gen_t *g, uint16_t record, uint16_t field, int checked) {
  if (checked) {
    tag_op(g, a64_ldr_w_len_x19_t(16, record));
    tag_op(g, a64_cmp_imm(16, field));
    tag_exit_if(g, IS_LS, PUDU_VM_INDEX_OOB);
  }
  tag_op(g, a64_ldr_x_x19_t(17, record));
}

/* Copies the slot at `at` past x17 into a register, or a register into it. */
static void tag_from_slot(tag_gen_t *g, uint16_t reg, uint16_t at) {
  if (tag_in_float(g, reg)) { tag_op(g, a64_ldr_d_field(tag_float_reg(g->plan.home[reg]), 17, at)); return; }
  if (!tag_in_slot(g, reg)) { tag_op(g, a64_ldr_x_field(g->plan.home[reg], 17, at)); return; }
  tag_op(g, a64_ldr_x_item_hdr(28, 17, at));
  tag_op(g, a64_ldr_x_field(27, 17, at));
  tag_slot(g, 1, 28, 27, reg);
}
static void tag_to_slot(tag_gen_t *g, uint16_t at, uint16_t reg) {
  if (tag_in_float(g, reg)) {
    tag_op(g, a64_str_x_item_hdr(24, 17, at));
    tag_op(g, a64_str_d_field(tag_float_reg(g->plan.home[reg]), 17, at));
    return;
  }
  uint8_t first = 23, second = g->plan.home[reg];
  if (tag_in_slot(g, reg)) { first = 28; second = 27; tag_slot(g, 0, first, second, reg); }
  tag_op(g, a64_str_x_item_hdr(first, 17, at));
  tag_op(g, a64_str_x_field(second, 17, at));
}

/* The three reads of a slot that may be marked sole, as pudu_val_inner does them. */
static void tag_inner(tag_gen_t *g, uint32_t use, uint16_t reg, uint16_t at) {
  enum { VIEW = 0, KEEP = 2 };
  if (!tag_in_slot(g, reg)) { tag_from_slot(g, reg, at); return; }
  tag_op(g, a64_ldr_x_item_hdr(28, 17, at));
  if (use == VIEW) {
    tag_op(g, a64_clear_sole(28, 28));
  } else if (use == KEEP) {
    uint32_t over = g->e.len;
    tag_op(g, 0);
    tag_op(g, a64_clear_sole(28, 28));
    tag_op(g, a64_str_x_item_hdr(28, 17, at));
    tag_point(g, over, A64_TBZ_SOLE | 28U, g->e.len);
  } else {
    tag_exit(g, A64_TBZ_SOLE | 28U, EXIT_STEP);
    tag_op(g, a64_clear_sole(28, 28));
  }
  tag_op(g, a64_ldr_x_field(27, 17, at));
  tag_slot(g, 1, 28, 27, reg);
}

/* Adds an item where the array already has room; the interpreter makes room. */
static void tag_push(tag_gen_t *g, uint16_t array, uint16_t item) {
  tag_op(g, a64_ldr_x_hdr_x19_t(16, array));
  tag_op(g, a64_cmp_w_imm(16, PUDU_VAL_ARRAY));
  tag_exit_if(g, IS_NE, EXIT_STEP);
  tag_op(g, a64_lsr_imm(16, 16, 32));
  tag_op(g, a64_cmp_imm(16, 8));
  tag_exit_if(g, IS_LO, EXIT_STEP);
  tag_op(g, a64_sub_imm(17, 16, 1));
  tag_op(g, a64_tst(17, 16));
  tag_exit_if(g, IS_EQ, EXIT_STEP);
  tag_op(g, a64_ldr_x_x19_t(17, array));
  tag_op(g, a64_subs(27, 17, 26));
  tag_op(g, a64_ldr_x_item_hdr(28, 25, 1));   /* arena->cap */
  tag_op(g, a64_cmp(27, 28));
  tag_exit_if(g, IS_HS, EXIT_STEP);
  tag_op(g, a64_add_lsl4(17, 17, 16));
  tag_to_slot(g, 0, item);
  tag_op(g, a64_add_imm(16, 16, 1));
  tag_op(g, 0xB9000260U | (((uint32_t)array * 4U + 1U) << 10) | 16U);   /* STR w16, the array's length */
}
_Static_assert(offsetof(pudu_arena_t, base) == 0 && offsetof(pudu_arena_t, used) == 8 && offsetof(pudu_arena_t, cap) == 16,
               "a region reads the arena's first three words");

#endif /* PUDU_VM_JIT_SLOTS_H */
