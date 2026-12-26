/*
 * Layer 3: pudu_vm_core.c — Computed-goto C11 register bytecode VM engines.
 *
 * Provides:
 *   1. pudu_vm_exec        — zero-overhead unboxed int64_t register engine
 *                            (while, for-range, bitwise/shift, checked 64-bit math).
 *   2. pudu_vm_exec_tagged — full-language tagged-value register engine with
 *                            arena allocation, call frames, floats, arrays,
 *                            flat records, and zero-copy strings.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h), Layer 1 (pudu_vm_arena.h, pudu_vm_value.h),
 *               Layer 2 (pudu_vm_ops.h, pudu_vm_frames.h).
 */

#include "pudu_vm_arena.h"
#include "pudu_vm_text.h"
#include "pudu_vm_frames.h"
#include "pudu_vm_isa.h"
#include "pudu_vm_map.h"
#include "pudu_vm_math.h"
#include "pudu_vm_ops.h"
#include "pudu_vm_value.h"
#include "pudu_vm_verify.h"
#include <math.h>

int32_t pudu_vm_verify_chunk(
    const uint64_t * restrict code,
    uint32_t code_len,
    uint32_t reg_cap,
    uint32_t max_op)
{
  return pudu_vm_verify(code, code_len, reg_cap, max_op);
}

extern int32_t pudu_vm_jit_exec(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc);

extern int32_t pudu_vm_jit_exec_call(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    uint32_t arity,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc);

extern int32_t pudu_vm_jit_exec_tagged(
    const uint64_t * restrict code,
    void * restrict vals,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc,
    void * restrict arena);

int32_t pudu_vm_exec_interp(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc);

int32_t pudu_vm_exec(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  int32_t jit_res = pudu_vm_jit_exec(code, regs, limit, running, fault_pc);
  if (PUDU_LIKELY(jit_res >= 0)) return jit_res;
  return pudu_vm_exec_interp(code, regs, limit, running, fault_pc);
}

int32_t pudu_vm_exec_interp(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{

  int64_t iters = 0;
  uint64_t insn;

#if defined(__GNUC__) || defined(__clang__)
  const uint64_t * restrict p = code;
  static const void * const dispatch[26] = {
    &&op_halt,      /* 0  */
    &&op_load_imm,  /* 1  */
    &&op_mov,       /* 2  */
    &&op_add,       /* 3  */
    &&op_sub,       /* 4  */
    &&op_mul,       /* 5  */
    &&op_div,       /* 6  */
    &&op_rem,       /* 7  */
    &&op_neg,       /* 8  */
    &&op_cmp_lt,    /* 9  */
    &&op_cmp_le,    /* 10 */
    &&op_cmp_gt,    /* 11 */
    &&op_cmp_ge,    /* 12 */
    &&op_cmp_eq,    /* 13 */
    &&op_cmp_ne,    /* 14 */
    &&op_not,       /* 15 */
    &&op_jz,        /* 16 */
    &&op_jnz,       /* 17 */
    &&op_jmp,       /* 18 */
    &&op_loop_back, /* 19 */
    &&op_bit_and,   /* 20 */
    &&op_bit_or,    /* 21 */
    &&op_bit_xor,   /* 22 */
    &&op_bit_not,   /* 23 */
    &&op_shl,       /* 24 */
    &&op_shr        /* 25 */
  };

#define FAULT_PC() ((int32_t)((p - code) - 1))
#define DISPATCH() do { insn = *p++; goto *dispatch[PUDU_DECODE_OP(insn)]; } while (0)

  DISPATCH();

op_halt:
  return PUDU_VM_OK;

op_load_imm:
  regs[PUDU_DECODE_DST(insn)] = (int64_t)(*p++);
  DISPATCH();

op_mov:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)];
  DISPATCH();

op_add: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_add64_checked(regs[PUDU_DECODE_SRC1(insn)], regs[PUDU_DECODE_SRC2(insn)], &out))) {
    *fault_pc = FAULT_PC();
    return PUDU_VM_OVERFLOW_ADD;
  }
  regs[PUDU_DECODE_DST(insn)] = out;
  DISPATCH();
}

op_sub: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_sub64_checked(regs[PUDU_DECODE_SRC1(insn)], regs[PUDU_DECODE_SRC2(insn)], &out))) {
    *fault_pc = FAULT_PC();
    return PUDU_VM_OVERFLOW_SUB;
  }
  regs[PUDU_DECODE_DST(insn)] = out;
  DISPATCH();
}

op_mul: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_mul64_checked(regs[PUDU_DECODE_SRC1(insn)], regs[PUDU_DECODE_SRC2(insn)], &out))) {
    *fault_pc = FAULT_PC();
    return PUDU_VM_OVERFLOW_MUL;
  }
  regs[PUDU_DECODE_DST(insn)] = out;
  DISPATCH();
}

op_div: {
  int64_t a = regs[PUDU_DECODE_SRC1(insn)];
  int64_t b = regs[PUDU_DECODE_SRC2(insn)];
  if (PUDU_UNLIKELY(b == 0)) { *fault_pc = FAULT_PC(); return PUDU_VM_DIV_ZERO; }
  if (PUDU_UNLIKELY(a == INT64_MIN && b == -1)) { *fault_pc = FAULT_PC(); return PUDU_VM_OVERFLOW_DIV; }
  regs[PUDU_DECODE_DST(insn)] = a / b;
  DISPATCH();
}

op_rem: {
  int64_t a = regs[PUDU_DECODE_SRC1(insn)];
  int64_t b = regs[PUDU_DECODE_SRC2(insn)];
  if (PUDU_UNLIKELY(b == 0)) { *fault_pc = FAULT_PC(); return PUDU_VM_DIV_ZERO; }
  regs[PUDU_DECODE_DST(insn)] = (a == INT64_MIN && b == -1) ? 0 : (a % b);
  DISPATCH();
}

op_neg: {
  int64_t a = regs[PUDU_DECODE_SRC1(insn)];
  if (PUDU_UNLIKELY(a == INT64_MIN)) { *fault_pc = FAULT_PC(); return PUDU_VM_OVERFLOW_NEG; }
  regs[PUDU_DECODE_DST(insn)] = -a;
  DISPATCH();
}

op_cmp_lt:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] < regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_le:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] <= regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_gt:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] > regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_ge:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] >= regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_eq:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] == regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_ne:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] != regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_not:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] == 0 ? 1 : 0;
  DISPATCH();

op_jz:
  if (regs[PUDU_DECODE_SRC1(insn)] == 0) p = code + PUDU_DECODE_SRC2(insn);
  DISPATCH();

op_jnz:
  if (regs[PUDU_DECODE_SRC1(insn)] != 0) p = code + PUDU_DECODE_SRC2(insn);
  DISPATCH();

op_jmp:
  p = code + PUDU_DECODE_SRC2(insn);
  DISPATCH();

op_loop_back:
  if (PUDU_UNLIKELY(pudu_vm_spent(&iters, limit, running))) {
    *fault_pc = FAULT_PC();
    return PUDU_VM_STEP_LIMIT;
  }
  p = code + PUDU_DECODE_SRC2(insn);
  DISPATCH();

op_bit_and:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] & regs[PUDU_DECODE_SRC2(insn)];
  DISPATCH();

op_bit_or:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] | regs[PUDU_DECODE_SRC2(insn)];
  DISPATCH();

op_bit_xor:
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] ^ regs[PUDU_DECODE_SRC2(insn)];
  DISPATCH();

op_bit_not:
  regs[PUDU_DECODE_DST(insn)] = ~regs[PUDU_DECODE_SRC1(insn)];
  DISPATCH();

op_shl: {
  uint64_t shift = (uint64_t)regs[PUDU_DECODE_SRC2(insn)] & 63U;
  regs[PUDU_DECODE_DST(insn)] = (int64_t)((uint64_t)regs[PUDU_DECODE_SRC1(insn)] << shift);
  DISPATCH();
}

op_shr: {
  uint64_t shift = (uint64_t)regs[PUDU_DECODE_SRC2(insn)] & 63U;
  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] >> shift;
  DISPATCH();
}

#undef DISPATCH
#undef FAULT_PC
#else
  uint32_t pc = 0;
  for (;;) {
    insn = code[pc++];
    switch (PUDU_DECODE_OP(insn)) {
      case PUDU_OP_HALT: return PUDU_VM_OK;
      case PUDU_OP_LOAD_IMM: regs[PUDU_DECODE_DST(insn)] = (int64_t)code[pc++]; break;
      case PUDU_OP_MOV: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)]; break;
      case PUDU_OP_ADD: {
        int64_t out;
        if (pudu_add64_checked(regs[PUDU_DECODE_SRC1(insn)], regs[PUDU_DECODE_SRC2(insn)], &out)) {
          *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_ADD;
        }
        regs[PUDU_DECODE_DST(insn)] = out;
        break;
      }
      case PUDU_OP_SUB: {
        int64_t out;
        if (pudu_sub64_checked(regs[PUDU_DECODE_SRC1(insn)], regs[PUDU_DECODE_SRC2(insn)], &out)) {
          *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_SUB;
        }
        regs[PUDU_DECODE_DST(insn)] = out;
        break;
      }
      case PUDU_OP_MUL: {
        int64_t out;
        if (pudu_mul64_checked(regs[PUDU_DECODE_SRC1(insn)], regs[PUDU_DECODE_SRC2(insn)], &out)) {
          *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_MUL;
        }
        regs[PUDU_DECODE_DST(insn)] = out;
        break;
      }
      case PUDU_OP_DIV: {
        int64_t a = regs[PUDU_DECODE_SRC1(insn)], b = regs[PUDU_DECODE_SRC2(insn)];
        if (b == 0) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_DIV_ZERO; }
        if (a == INT64_MIN && b == -1) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_DIV; }
        regs[PUDU_DECODE_DST(insn)] = a / b;
        break;
      }
      case PUDU_OP_REM: {
        int64_t a = regs[PUDU_DECODE_SRC1(insn)], b = regs[PUDU_DECODE_SRC2(insn)];
        if (b == 0) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_DIV_ZERO; }
        regs[PUDU_DECODE_DST(insn)] = (a == INT64_MIN && b == -1) ? 0 : (a % b);
        break;
      }
      case PUDU_OP_NEG: {
        int64_t a = regs[PUDU_DECODE_SRC1(insn)];
        if (a == INT64_MIN) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_NEG; }
        regs[PUDU_DECODE_DST(insn)] = -a;
        break;
      }
      case PUDU_OP_CMP_LT: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] <  regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0; break;
      case PUDU_OP_CMP_LE: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] <= regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0; break;
      case PUDU_OP_CMP_GT: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] >  regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0; break;
      case PUDU_OP_CMP_GE: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] >= regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0; break;
      case PUDU_OP_CMP_EQ: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] == regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0; break;
      case PUDU_OP_CMP_NE: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] != regs[PUDU_DECODE_SRC2(insn)] ? 1 : 0; break;
      case PUDU_OP_NOT:    regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] == 0 ? 1 : 0; break;
      case PUDU_OP_JZ:     if (regs[PUDU_DECODE_SRC1(insn)] == 0) pc = PUDU_DECODE_SRC2(insn); break;
      case PUDU_OP_JNZ:    if (regs[PUDU_DECODE_SRC1(insn)] != 0) pc = PUDU_DECODE_SRC2(insn); break;
      case PUDU_OP_JMP:    pc = PUDU_DECODE_SRC2(insn); break;
      case PUDU_OP_LOOP_BACK:
        if (pudu_vm_spent(&iters, limit, running)) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_STEP_LIMIT; }
        pc = PUDU_DECODE_SRC2(insn);
        break;
      case PUDU_OP_BIT_AND: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] & regs[PUDU_DECODE_SRC2(insn)]; break;
      case PUDU_OP_BIT_OR:  regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] | regs[PUDU_DECODE_SRC2(insn)]; break;
      case PUDU_OP_BIT_XOR: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] ^ regs[PUDU_DECODE_SRC2(insn)]; break;
      case PUDU_OP_BIT_NOT: regs[PUDU_DECODE_DST(insn)] = ~regs[PUDU_DECODE_SRC1(insn)]; break;
      case PUDU_OP_SHL: regs[PUDU_DECODE_DST(insn)] = (int64_t)((uint64_t)regs[PUDU_DECODE_SRC1(insn)] << ((uint64_t)regs[PUDU_DECODE_SRC2(insn)] & 63U)); break;
      case PUDU_OP_SHR: regs[PUDU_DECODE_DST(insn)] = regs[PUDU_DECODE_SRC1(insn)] >> ((uint64_t)regs[PUDU_DECODE_SRC2(insn)] & 63U); break;
      default: *fault_pc = (int32_t)(pc - 1); return PUDU_VM_BAD_OP;
    }
  }
#endif
}

int32_t pudu_vm_exec_tagged_interp(
    const uint64_t * restrict code,
    pudu_val_t * restrict vals,
    uint32_t val_cap,
    uint8_t * restrict arena_buf,
    size_t arena_cap,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc);

/* A map's answer as an Option. A value that is not one word stands in storage
   of its own, since the entry may be written or moved while the answer is held. */
static inline pudu_vm_fault_t pudu_val_option(pudu_arena_t *arena, const pudu_map_slot_t *found, pudu_val_t *out) {
  out->kind = PUDU_VAL_VARIANT;
  out->len  = found ? 1U : 0U;
  out->as.i = 0;
  if (!found) return PUDU_VM_OK;
  if (found->val.kind <= PUDU_VAL_FLOAT) { out->as.i = found->val.as.i; return PUDU_VM_OK; }
  pudu_val_t *held = (pudu_val_t *)pudu_arena_alloc(arena, sizeof *held);
  if (PUDU_UNLIKELY(!held)) return PUDU_VM_OOM;
  *held = found->val;
  out->as.items = held;
  return PUDU_VM_OK;
}

static inline pudu_val_t pudu_val_bytes_at(const pudu_val_t *bytes, int64_t idx) {
  pudu_val_t v;
  int inside = idx >= 0 && (uint64_t)idx < (uint64_t)bytes->len;
  v.kind = PUDU_VAL_VARIANT;
  v.len  = inside ? 1U : 0U;
  v.as.i = inside ? (int64_t)bytes->as.bytes[idx] : 0;
  return v;
}

static inline int pudu_val_variant_eq(const pudu_val_t *a, const pudu_val_t *b) {
  return a->len == b->len && a->as.i == b->as.i;
}

/* Gives an array or record storage of its own. What stands behind its items is
   then reached from both, so no item of either is marked sole any more. */
static inline pudu_vm_fault_t pudu_val_separate(pudu_arena_t *arena, pudu_val_t *val) {
  if (val->len == 0U) return PUDU_VM_OK;
  /* ARRAY_PUSH reads an arena array of length n >= 8 that is not a power
     of two as holding room up to the next power of two. */
  uint64_t cap = 8U;
  while (cap < (uint64_t)val->len) cap <<= 1;
  if (val->kind == PUDU_VAL_RECORD) cap = val->len;
  pudu_val_t *items = (pudu_val_t *)pudu_arena_alloc(arena, (size_t)cap * sizeof(pudu_val_t));
  if (PUDU_UNLIKELY(!items)) return PUDU_VM_OOM;
  for (uint32_t i = 0; i < val->len; i++) {
    if (PUDU_UNLIKELY(val->as.items[i].kind & PUDU_VAL_SOLE)) val->as.items[i].kind &= ~PUDU_VAL_SOLE;
    items[i] = val->as.items[i];
  }
  val->as.items = items;
  return PUDU_VM_OK;
}

enum { PUDU_INNER_VIEW = 0, PUDU_INNER_KEEP = 2, PUDU_INNER_OWN = 4 };

/* An array or record read out of the slot that holds it, for one of the three
   uses above; the register never carries the mark. */
static inline pudu_vm_fault_t pudu_val_inner(pudu_arena_t *arena, int use, pudu_val_t *slot, pudu_val_t *out) {
  int sole = (slot->kind & PUDU_VAL_SOLE) != 0U;
  pudu_val_t held = *slot;
  held.kind &= ~PUDU_VAL_SOLE;
  if (use == PUDU_INNER_KEEP && sole) slot->kind = held.kind;
  if (use == PUDU_INNER_OWN && !sole) {
    pudu_vm_fault_t st = pudu_val_separate(arena, &held);
    if (PUDU_UNLIKELY(st != PUDU_VM_OK)) return st;
    *slot = held;
    slot->kind |= PUDU_VAL_SOLE;
  }
  *out = held;
  return PUDU_VM_OK;
}

/* Adds an item after an array's last: in place while the arena's array has
   room, which one of length n >= 8 has up to the next power of two. */
static inline pudu_vm_fault_t pudu_val_push(pudu_arena_t *arena, pudu_val_t *arr, const pudu_val_t *item) {
  if (PUDU_UNLIKELY(arr->kind != PUDU_VAL_ARRAY)) return PUDU_VM_BAD_OP;
  uint32_t n = arr->len;
  pudu_val_t added = *item;
  const uint8_t *held = (const uint8_t *)arr->as.items;
  int in_arena = held != NULL && held >= arena->base && held < arena->base + arena->cap;
  if (!in_arena || n < 8U || (n & (n - 1U)) == 0U) {
    uint32_t new_cap = (n < 8U) ? 8U : (n * 2U);
    if (PUDU_UNLIKELY(new_cap <= n)) return PUDU_VM_OOM;
    pudu_val_t *room = (pudu_val_t *)pudu_arena_alloc(arena, (size_t)new_cap * sizeof(pudu_val_t));
    if (PUDU_UNLIKELY(!room)) return PUDU_VM_OOM;
    if (n > 0U && held != NULL) memcpy(room, held, (size_t)n * sizeof(pudu_val_t));
    arr->as.items = room;
  }
  arr->as.items[n] = added;
  arr->len = n + 1U;
  return PUDU_VM_OK;
}

/* Fixed-width integer and map instructions (51..66), shared by both
   dispatch forms of the tagged engine. */
static inline int32_t pudu_tagged_extended(uint64_t insn, pudu_val_t * restrict fr, pudu_arena_t *arena) {
  uint16_t dst = PUDU_DECODE_DST(insn), s1 = PUDU_DECODE_SRC1(insn), s2 = PUDU_DECODE_SRC2(insn);
  switch (PUDU_DECODE_OP(insn)) {
    case PUDU_OP_CHECK_RANGE: {
      if (PUDU_UNLIKELY(s1 >= PUDU_RANGE_COUNT)) return PUDU_VM_BAD_OP;
      int64_t v = fr[dst].as.i;
      if (PUDU_UNLIKELY(v < pudu_range_table[s1].lo || v > pudu_range_table[s1].hi)) return PUDU_VM_RANGE;
      return PUDU_VM_OK;
    }
    case PUDU_OP_WRAP:
      if (PUDU_UNLIKELY(s2 >= PUDU_RANGE_COUNT)) return PUDU_VM_BAD_OP;
      fr[dst] = pudu_val_int(pudu_range_wrap(s2, fr[s1].as.i));
      return PUDU_VM_OK;
    case PUDU_OP_SHIFT_CHECK: {
      int64_t count = fr[s1].as.i;
      if (dst == 0U && count < 0) return PUDU_VM_SHIFT_NEGATIVE;
      if ((uint64_t)count >= (uint64_t)s2) return PUDU_VM_SHIFT_WIDE;
      return PUDU_VM_OK;
    }
    case PUDU_OP_UADD: {
      uint64_t out;
      if (pudu_uadd64_checked((uint64_t)fr[s1].as.i, (uint64_t)fr[s2].as.i, &out)) return PUDU_VM_OVERFLOW_ADD;
      fr[dst] = pudu_val_int((int64_t)out);
      return PUDU_VM_OK;
    }
    case PUDU_OP_USUB: {
      uint64_t out;
      if (pudu_usub64_checked((uint64_t)fr[s1].as.i, (uint64_t)fr[s2].as.i, &out)) return PUDU_VM_OVERFLOW_SUB;
      fr[dst] = pudu_val_int((int64_t)out);
      return PUDU_VM_OK;
    }
    case PUDU_OP_UMUL: {
      uint64_t out;
      if (pudu_umul64_checked((uint64_t)fr[s1].as.i, (uint64_t)fr[s2].as.i, &out)) return PUDU_VM_OVERFLOW_MUL;
      fr[dst] = pudu_val_int((int64_t)out);
      return PUDU_VM_OK;
    }
    case PUDU_OP_UDIV:
    case PUDU_OP_UREM: {
      uint64_t a = (uint64_t)fr[s1].as.i, b = (uint64_t)fr[s2].as.i;
      if (b == 0U) return PUDU_VM_DIV_ZERO;
      fr[dst] = pudu_val_int((int64_t)(PUDU_DECODE_OP(insn) == PUDU_OP_UDIV ? a / b : a % b));
      return PUDU_VM_OK;
    }
    case PUDU_OP_UCMP_LT: fr[dst] = pudu_val_bool((uint64_t)fr[s1].as.i <  (uint64_t)fr[s2].as.i); return PUDU_VM_OK;
    case PUDU_OP_UCMP_LE: fr[dst] = pudu_val_bool((uint64_t)fr[s1].as.i <= (uint64_t)fr[s2].as.i); return PUDU_VM_OK;
    case PUDU_OP_USHR:
      fr[dst] = pudu_val_int((int64_t)((uint64_t)fr[s1].as.i >> ((uint64_t)fr[s2].as.i & 63U)));
      return PUDU_VM_OK;
    case PUDU_OP_MAP_GET:
    case PUDU_OP_MAP_CONTAINS: {
      if (PUDU_UNLIKELY(fr[s1].kind != PUDU_VAL_MAP)) return PUDU_VM_BAD_OP;
      pudu_map_slot_t *found;
      pudu_vm_fault_t st = pudu_map_lookup(arena, fr[s1].as.map, &fr[s2], &found);
      if (PUDU_UNLIKELY(st != PUDU_VM_OK)) return st;
      if (PUDU_DECODE_OP(insn) == PUDU_OP_MAP_GET) return pudu_val_option(arena, found, &fr[dst]);
      fr[dst] = pudu_val_bool(found != NULL);
      return PUDU_VM_OK;
    }
    case PUDU_OP_MAP_INSERT:
    case PUDU_OP_MAP_REMOVE: {
      pudu_val_t *m = &fr[dst];
      if (PUDU_UNLIKELY(m->kind != PUDU_VAL_MAP)) return PUDU_VM_BAD_OP;
      pudu_vm_fault_t st = PUDU_DECODE_OP(insn) == PUDU_OP_MAP_INSERT
        ? pudu_map_insert(arena, m->as.map, &fr[s1], fr[s2])
        : pudu_map_remove(arena, m->as.map, &fr[s1]);
      if (PUDU_UNLIKELY(st != PUDU_VM_OK)) return st;
      m->len = m->as.map->count;
      return PUDU_VM_OK;
    }
    case PUDU_OP_MAP_SIZE:
      if (PUDU_UNLIKELY(fr[s1].kind != PUDU_VAL_MAP)) return PUDU_VM_BAD_OP;
      fr[dst] = pudu_val_int((int64_t)fr[s1].as.map->count);
      return PUDU_VM_OK;
    case PUDU_OP_ARRAY_POP:
      if (PUDU_UNLIKELY(fr[dst].kind != PUDU_VAL_ARRAY)) return PUDU_VM_BAD_OP;
      if (fr[dst].len > 0U) fr[dst].len -= 1U;
      return PUDU_VM_OK;
    case PUDU_OP_STR_CONCAT: {
      pudu_val_t left = fr[s1], right = fr[s2];
      if (PUDU_UNLIKELY(left.kind != PUDU_VAL_STR || right.kind != PUDU_VAL_STR)) return PUDU_VM_BAD_OP;
      if (left.len == 0U) { fr[dst] = right; return PUDU_VM_OK; }
      return pudu_val_append(arena, left, right.as.bytes, right.len, &fr[dst]);
    }
    case PUDU_OP_STR_PUT_SIGNED:
    case PUDU_OP_STR_PUT_UNSIGNED:
    case PUDU_OP_STR_PUT_BOOL:
    case PUDU_OP_STR_PUT_CHARACTER: {
      uint8_t text[PUDU_INT_TEXT_MAX];
      if (PUDU_UNLIKELY(fr[s1].kind != PUDU_VAL_STR)) return PUDU_VM_BAD_OP;
      size_t at = pudu_scalar_text(text, fr[s2].as.i, (uint32_t)PUDU_DECODE_OP(insn) - PUDU_OP_STR_PUT_SIGNED);
      return pudu_val_append(arena, fr[s1], text + at, (uint32_t)(sizeof text - at), &fr[dst]);
    }
    case PUDU_OP_ARRAY_COPY:
      if (PUDU_UNLIKELY(fr[dst].kind != PUDU_VAL_ARRAY && fr[dst].kind != PUDU_VAL_RECORD)) return PUDU_VM_BAD_OP;
      return pudu_val_separate(arena, &fr[dst]);
    case PUDU_OP_ARRAY_OWN: {
      if (fr[s1].as.i != 0) return PUDU_VM_OK;
      if (PUDU_UNLIKELY(fr[dst].kind != PUDU_VAL_ARRAY && fr[dst].kind != PUDU_VAL_RECORD)) return PUDU_VM_BAD_OP;
      pudu_vm_fault_t st = pudu_val_separate(arena, &fr[dst]);
      if (st == PUDU_VM_OK) fr[s1] = pudu_val_int(1);
      return st;
    }
    case PUDU_OP_VIEW_ITEM:
    case PUDU_OP_KEEP_ITEM:
    case PUDU_OP_OWN_ITEM: {
      int64_t idx = fr[s2].as.i;
      if (PUDU_UNLIKELY(idx < 0 || (uint64_t)idx >= (uint64_t)fr[s1].len)) return PUDU_VM_INDEX_OOB;
      return pudu_val_inner(arena, PUDU_DECODE_OP(insn) - PUDU_OP_VIEW_ITEM, &fr[s1].as.items[idx], &fr[dst]);
    }
    case PUDU_OP_VIEW_FIELD:
    case PUDU_OP_KEEP_FIELD:
    case PUDU_OP_OWN_FIELD:
      if (PUDU_UNLIKELY((uint32_t)s2 >= fr[s1].len)) return PUDU_VM_INDEX_OOB;
      return pudu_val_inner(arena, PUDU_DECODE_OP(insn) - PUDU_OP_VIEW_FIELD, &fr[s1].as.items[s2], &fr[dst]);
    case PUDU_OP_PUT_ITEM: {
      int64_t idx = fr[s1].as.i;
      if (PUDU_UNLIKELY(idx < 0 || (uint64_t)idx >= (uint64_t)fr[dst].len)) return PUDU_VM_INDEX_OOB;
      fr[dst].as.items[idx] = fr[s2];
      fr[dst].as.items[idx].kind |= PUDU_VAL_SOLE;
      return PUDU_VM_OK;
    }
    case PUDU_OP_PUT_FIELD:
      if (PUDU_UNLIKELY((uint32_t)s1 >= fr[dst].len)) return PUDU_VM_INDEX_OOB;
      fr[dst].as.items[s1] = fr[s2];
      fr[dst].as.items[s1].kind |= PUDU_VAL_SOLE;
      return PUDU_VM_OK;
    case PUDU_OP_STR_OF: return pudu_val_text_of(arena, fr[s1].as.i, s2, &fr[dst]);
    case PUDU_OP_STR_SCALARS:
      if (PUDU_UNLIKELY(fr[s1].kind != PUDU_VAL_STR)) return PUDU_VM_BAD_OP;
      fr[dst] = pudu_val_int(pudu_text_scalars(arena, fr[s1].as.bytes, fr[s1].len));
      return PUDU_VM_OK;
    case PUDU_OP_STR_TO_INT:
      if (PUDU_UNLIKELY(fr[s1].kind != PUDU_VAL_STR)) return PUDU_VM_BAD_OP;
      fr[dst] = pudu_val_whole(fr[s1].as.bytes, fr[s1].len);
      return PUDU_VM_OK;
    case PUDU_OP_GET_VARIANT_FIELD:
      if (PUDU_UNLIKELY(fr[s1].kind != PUDU_VAL_VARIANT)) return PUDU_VM_BAD_OP;
      fr[dst] = fr[s1].as.items[s2];
      return PUDU_VM_OK;
    case PUDU_OP_ARENA_MARK:
      fr[dst] = pudu_val_int((int64_t)pudu_arena_mark(arena));
      return PUDU_VM_OK;
    case PUDU_OP_ARENA_RESET:
      pudu_arena_restore(arena, (size_t)fr[s1].as.i);
      return PUDU_VM_OK;
    case PUDU_OP_ROUND:
    case PUDU_OP_INT_TO_FLOAT:
    case PUDU_OP_FLOAT_TO_INT:
    case PUDU_OP_FLOAT_BITS:
    case PUDU_OP_BITS_FLOAT:
    case PUDU_OP_MATH:
      return pudu_vm_math(insn, fr);
    default:
      return PUDU_VM_BAD_OP;
  }
}

/* One instruction of a region that runs as machine code, on its slots. */
int32_t pudu_vm_tagged_step(uint64_t insn, pudu_val_t *fr, pudu_arena_t *arena) {
  uint16_t dst = PUDU_DECODE_DST(insn), s1 = PUDU_DECODE_SRC1(insn), s2 = PUDU_DECODE_SRC2(insn);
  switch (PUDU_DECODE_OP(insn)) {
    case PUDU_OP_ARRAY_PUSH:  return (int32_t)pudu_val_push(arena, &fr[dst], &fr[s1]);
    case PUDU_OP_MAKE_RECORD: return (int32_t)pudu_val_record_make(arena, &fr[s1], (uint32_t)s2, &fr[dst]);
    default:                  return pudu_tagged_extended(insn, fr, arena);
  }
}

int32_t pudu_vm_exec_tagged(
    const uint64_t * restrict code,
    pudu_val_t * restrict vals,
    uint32_t val_cap,
    uint8_t * restrict arena_buf,
    size_t arena_cap,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  pudu_arena_t arena;
  pudu_arena_init(&arena, arena_buf, arena_cap);
  int32_t jit_res = pudu_vm_jit_exec_tagged(code, (void *)vals, limit, running, fault_pc, &arena);
  if (PUDU_LIKELY(jit_res >= 0)) return jit_res;
  return pudu_vm_exec_tagged_interp(code, vals, val_cap, arena_buf, arena_cap, limit, running, fault_pc);
}

int32_t pudu_vm_exec_tagged_interp(
    const uint64_t * restrict code,
    pudu_val_t * restrict vals,
    uint32_t val_cap,
    uint8_t * restrict arena_buf,
    size_t arena_cap,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{

  pudu_arena_t arena;
  pudu_vm_stack_t stack;
  pudu_arena_init(&arena, arena_buf, arena_cap);
  pudu_vm_stack_init(&stack);

  const uint64_t * restrict p = code;
  uint32_t base = 0;
  pudu_val_t * restrict fr = vals;
  int64_t iters = 0;
  uint64_t insn;

#if defined(__GNUC__) || defined(__clang__)
  static const void * const dispatch[PUDU_OP_COUNT] = {
    &&t_halt,        /* 0  */
    &&t_load_imm,    /* 1  */
    &&t_mov,         /* 2  */
    &&t_add,         /* 3  */
    &&t_sub,         /* 4  */
    &&t_mul,         /* 5  */
    &&t_div,         /* 6  */
    &&t_rem,         /* 7  */
    &&t_neg,         /* 8  */
    &&t_cmp_lt,      /* 9  */
    &&t_cmp_le,      /* 10 */
    &&t_cmp_gt,      /* 11 */
    &&t_cmp_ge,      /* 12 */
    &&t_cmp_eq,      /* 13 */
    &&t_cmp_ne,      /* 14 */
    &&t_not,         /* 15 */
    &&t_jz,          /* 16 */
    &&t_jnz,         /* 17 */
    &&t_jmp,         /* 18 */
    &&t_loop_back,   /* 19 */
    &&t_bit_and,     /* 20 */
    &&t_bit_or,      /* 21 */
    &&t_bit_xor,     /* 22 */
    &&t_bit_not,     /* 23 */
    &&t_shl,         /* 24 */
    &&t_shr,         /* 25 */
    &&t_fadd,        /* 26 */
    &&t_fsub,        /* 27 */
    &&t_fmul,        /* 28 */
    &&t_fdiv,        /* 29 */
    &&t_fneg,        /* 30 */
    &&t_fcmp_lt,     /* 31 */
    &&t_fcmp_le,     /* 32 */
    &&t_fcmp_eq,     /* 33 */
    &&t_call,        /* 34 */
    &&t_tailcall,    /* 35 */
    &&t_ret,         /* 36 */
    &&t_make_record, /* 37 */
    &&t_get_field,   /* 38 */
    &&t_set_field,   /* 39 */
    &&t_array_get,   /* 40 */
    &&t_array_len,   /* 41 */
    &&t_str_len,     /* 42 */
    &&t_str_eq,      /* 43 */
    &&t_array_set,    /* 44 */
    &&t_fsqrt,        /* 45 */
    &&t_fabs,         /* 46 */
    &&t_array_push,   /* 47 */
    &&t_make_variant, /* 48 */
    &&t_get_tag,      /* 49 */
    &&t_get_payload,  /* 50 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 51..54 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 55..58 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 59..62 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 63..66 */
    &&t_extended, &&t_extended, &&t_extended,               /* 67..69 */
    &&t_bytes_at, &&t_variant_eq,                           /* 70..71 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 72..75 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 76..79 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 80..83 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 84..87 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 88..91 */
    &&t_extended, &&t_extended, &&t_extended, &&t_extended, /* 92..95 */
    &&t_extended                                            /* 96 */
  };
  _Static_assert(sizeof dispatch / sizeof dispatch[0] == PUDU_OP_COUNT, "tagged dispatch covers every opcode");

#define TFAULT() ((int32_t)((p - code) - 1))
#define TDISPATCH() do { \
    insn = *p++; \
    uint8_t op_ = PUDU_DECODE_OP(insn); \
    if (PUDU_UNLIKELY(op_ >= PUDU_OP_COUNT)) { *fault_pc = TFAULT(); return PUDU_VM_BAD_OP; } \
    goto *dispatch[op_]; \
  } while (0)

  TDISPATCH();

t_halt: return PUDU_VM_OK;
t_load_imm: fr[PUDU_DECODE_DST(insn)] = pudu_val_int((int64_t)(*p++)); TDISPATCH();
t_mov: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)]; TDISPATCH();
t_add: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_add64_checked(fr[PUDU_DECODE_SRC1(insn)].as.i, fr[PUDU_DECODE_SRC2(insn)].as.i, &out))) {
    *fault_pc = TFAULT(); return PUDU_VM_OVERFLOW_ADD;
  }
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int(out);
  TDISPATCH();
}
t_sub: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_sub64_checked(fr[PUDU_DECODE_SRC1(insn)].as.i, fr[PUDU_DECODE_SRC2(insn)].as.i, &out))) {
    *fault_pc = TFAULT(); return PUDU_VM_OVERFLOW_SUB;
  }
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int(out);
  TDISPATCH();
}
t_mul: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_mul64_checked(fr[PUDU_DECODE_SRC1(insn)].as.i, fr[PUDU_DECODE_SRC2(insn)].as.i, &out))) {
    *fault_pc = TFAULT(); return PUDU_VM_OVERFLOW_MUL;
  }
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int(out);
  TDISPATCH();
}
t_div: {
  int64_t a = fr[PUDU_DECODE_SRC1(insn)].as.i, b = fr[PUDU_DECODE_SRC2(insn)].as.i;
  if (PUDU_UNLIKELY(b == 0)) { *fault_pc = TFAULT(); return PUDU_VM_DIV_ZERO; }
  if (PUDU_UNLIKELY(a == INT64_MIN && b == -1)) { *fault_pc = TFAULT(); return PUDU_VM_OVERFLOW_DIV; }
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int(a / b);
  TDISPATCH();
}
t_rem: {
  int64_t a = fr[PUDU_DECODE_SRC1(insn)].as.i, b = fr[PUDU_DECODE_SRC2(insn)].as.i;
  if (PUDU_UNLIKELY(b == 0)) { *fault_pc = TFAULT(); return PUDU_VM_DIV_ZERO; }
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int((a == INT64_MIN && b == -1) ? 0 : (a % b));
  TDISPATCH();
}
t_neg: {
  int64_t a = fr[PUDU_DECODE_SRC1(insn)].as.i;
  if (PUDU_UNLIKELY(a == INT64_MIN)) { *fault_pc = TFAULT(); return PUDU_VM_OVERFLOW_NEG; }
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int(-a);
  TDISPATCH();
}
t_cmp_lt: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.i <  fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_cmp_le: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.i <= fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_cmp_gt: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.i >  fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_cmp_ge: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.i >= fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_cmp_eq: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.i == fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_cmp_ne: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.i != fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_not:    fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.i == 0); TDISPATCH();
t_jz:     if (fr[PUDU_DECODE_SRC1(insn)].as.i == 0) p = code + PUDU_DECODE_SRC2(insn); TDISPATCH();
t_jnz:    if (fr[PUDU_DECODE_SRC1(insn)].as.i != 0) p = code + PUDU_DECODE_SRC2(insn); TDISPATCH();
t_jmp:    p = code + PUDU_DECODE_SRC2(insn); TDISPATCH();
t_loop_back:
  if (PUDU_UNLIKELY(pudu_vm_spent(&iters, limit, running))) { *fault_pc = TFAULT(); return PUDU_VM_STEP_LIMIT; }
  p = code + PUDU_DECODE_SRC2(insn);
  TDISPATCH();
t_bit_and: fr[PUDU_DECODE_DST(insn)] = pudu_val_int(fr[PUDU_DECODE_SRC1(insn)].as.i & fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_bit_or:  fr[PUDU_DECODE_DST(insn)] = pudu_val_int(fr[PUDU_DECODE_SRC1(insn)].as.i | fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_bit_xor: fr[PUDU_DECODE_DST(insn)] = pudu_val_int(fr[PUDU_DECODE_SRC1(insn)].as.i ^ fr[PUDU_DECODE_SRC2(insn)].as.i); TDISPATCH();
t_bit_not: fr[PUDU_DECODE_DST(insn)] = pudu_val_int(~fr[PUDU_DECODE_SRC1(insn)].as.i); TDISPATCH();
t_shl:     fr[PUDU_DECODE_DST(insn)] = pudu_val_int((int64_t)((uint64_t)fr[PUDU_DECODE_SRC1(insn)].as.i << ((uint64_t)fr[PUDU_DECODE_SRC2(insn)].as.i & 63U))); TDISPATCH();
t_shr:     fr[PUDU_DECODE_DST(insn)] = pudu_val_int(fr[PUDU_DECODE_SRC1(insn)].as.i >> ((uint64_t)fr[PUDU_DECODE_SRC2(insn)].as.i & 63U)); TDISPATCH();
t_fadd:    fr[PUDU_DECODE_DST(insn)] = pudu_val_float(fr[PUDU_DECODE_SRC1(insn)].as.f + fr[PUDU_DECODE_SRC2(insn)].as.f); TDISPATCH();
t_fsub:    fr[PUDU_DECODE_DST(insn)] = pudu_val_float(fr[PUDU_DECODE_SRC1(insn)].as.f - fr[PUDU_DECODE_SRC2(insn)].as.f); TDISPATCH();
t_fmul:    fr[PUDU_DECODE_DST(insn)] = pudu_val_float(fr[PUDU_DECODE_SRC1(insn)].as.f * fr[PUDU_DECODE_SRC2(insn)].as.f); TDISPATCH();
t_fdiv:    fr[PUDU_DECODE_DST(insn)] = pudu_val_float(fr[PUDU_DECODE_SRC1(insn)].as.f / fr[PUDU_DECODE_SRC2(insn)].as.f); TDISPATCH();
t_fneg:    fr[PUDU_DECODE_DST(insn)] = pudu_val_float(-fr[PUDU_DECODE_SRC1(insn)].as.f); TDISPATCH();
t_fcmp_lt: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.f <  fr[PUDU_DECODE_SRC2(insn)].as.f); TDISPATCH();
t_fcmp_le: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.f <= fr[PUDU_DECODE_SRC2(insn)].as.f); TDISPATCH();
t_fcmp_eq: fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(fr[PUDU_DECODE_SRC1(insn)].as.f == fr[PUDU_DECODE_SRC2(insn)].as.f); TDISPATCH();
t_call: {
  /* Every frame is `stride` registers wide, so the callee's window must fit whole. */
  uint32_t stride = (uint32_t)PUDU_DECODE_SRC1(insn);
  uint32_t new_base = base + stride;
  if (PUDU_UNLIKELY(pudu_vm_spent(&iters, limit, running))) { *fault_pc = TFAULT(); return PUDU_VM_STEP_LIMIT; }
  if (PUDU_UNLIKELY(new_base + stride > val_cap)) { *fault_pc = TFAULT(); return PUDU_VM_STACK_OVERFLOW; }
  pudu_vm_fault_t st = pudu_vm_stack_push(&stack, p, base, PUDU_DECODE_DST(insn));
  if (PUDU_UNLIKELY(st != PUDU_VM_OK)) { *fault_pc = TFAULT(); return (int32_t)st; }
  base = new_base;
  fr = vals + base;
  p = code + PUDU_DECODE_SRC2(insn);
  TDISPATCH();
}
t_tailcall:
  if (PUDU_UNLIKELY(pudu_vm_spent(&iters, limit, running))) { *fault_pc = TFAULT(); return PUDU_VM_STEP_LIMIT; }
  p = code + PUDU_DECODE_SRC2(insn);
  TDISPATCH();
t_ret: {
  pudu_val_t rv = fr[PUDU_DECODE_SRC1(insn)];
  pudu_vm_frame_t frame;
  if (PUDU_UNLIKELY(!pudu_vm_stack_pop(&stack, &frame))) {
    vals[0] = rv;
    return PUDU_VM_OK;
  }
  base = frame.base_reg;
  fr = vals + base;
  fr[frame.dst_reg] = rv;
  p = frame.return_pc;
  TDISPATCH();
}
t_make_record: {
  pudu_vm_fault_t st = pudu_val_record_make(&arena, &fr[PUDU_DECODE_SRC1(insn)], (uint32_t)PUDU_DECODE_SRC2(insn), &fr[PUDU_DECODE_DST(insn)]);
  if (PUDU_UNLIKELY(st != PUDU_VM_OK)) { *fault_pc = TFAULT(); return (int32_t)st; }
  TDISPATCH();
}
t_get_field: {
  const pudu_val_t *rec = &fr[PUDU_DECODE_SRC1(insn)];
  uint16_t idx = PUDU_DECODE_SRC2(insn);
  if (PUDU_UNLIKELY((uint32_t)idx >= rec->len)) { *fault_pc = TFAULT(); return PUDU_VM_INDEX_OOB; }
  fr[PUDU_DECODE_DST(insn)] = rec->as.items[idx];
  TDISPATCH();
}
t_set_field: {
  pudu_val_t *rec = &fr[PUDU_DECODE_DST(insn)];
  uint16_t idx = PUDU_DECODE_SRC1(insn);
  if (PUDU_UNLIKELY((uint32_t)idx >= rec->len)) { *fault_pc = TFAULT(); return PUDU_VM_INDEX_OOB; }
  rec->as.items[idx] = fr[PUDU_DECODE_SRC2(insn)];
  TDISPATCH();
}
t_array_get: {
  pudu_vm_fault_t st = pudu_val_array_get(&fr[PUDU_DECODE_SRC1(insn)], fr[PUDU_DECODE_SRC2(insn)].as.i, &fr[PUDU_DECODE_DST(insn)]);
  if (PUDU_UNLIKELY(st != PUDU_VM_OK)) { *fault_pc = TFAULT(); return (int32_t)st; }
  TDISPATCH();
}
t_array_len:
t_str_len:
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int((int64_t)fr[PUDU_DECODE_SRC1(insn)].len);
  TDISPATCH();
t_str_eq:
  fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(pudu_val_str_eq(&fr[PUDU_DECODE_SRC1(insn)], &fr[PUDU_DECODE_SRC2(insn)]));
  TDISPATCH();
t_array_set: {
  pudu_val_t *arr = &fr[PUDU_DECODE_DST(insn)];
  int64_t idx = fr[PUDU_DECODE_SRC1(insn)].as.i;
  if (PUDU_UNLIKELY(arr->kind != PUDU_VAL_ARRAY || idx < 0 || (uint64_t)idx >= (uint64_t)arr->len)) {
    *fault_pc = TFAULT();
    return PUDU_VM_INDEX_OOB;
  }
  arr->as.items[idx] = fr[PUDU_DECODE_SRC2(insn)];
  TDISPATCH();
}
t_fsqrt:
  fr[PUDU_DECODE_DST(insn)] = pudu_val_float(sqrt(fr[PUDU_DECODE_SRC1(insn)].as.f));
  TDISPATCH();
t_fabs:
  fr[PUDU_DECODE_DST(insn)] = pudu_val_float(fabs(fr[PUDU_DECODE_SRC1(insn)].as.f));
  TDISPATCH();
t_array_push: {
  pudu_vm_fault_t st = pudu_val_push(&arena, &fr[PUDU_DECODE_DST(insn)], &fr[PUDU_DECODE_SRC1(insn)]);
  if (PUDU_UNLIKELY(st != PUDU_VM_OK)) { *fault_pc = TFAULT(); return (int32_t)st; }
  TDISPATCH();
}
t_make_variant: {
  pudu_val_t v;
  v.kind = PUDU_VAL_VARIANT;
  v.len  = (uint32_t)PUDU_DECODE_SRC1(insn);
  v.as.i = fr[PUDU_DECODE_SRC2(insn)].as.i;
  fr[PUDU_DECODE_DST(insn)] = v;
  TDISPATCH();
}
t_get_tag:
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int((int64_t)fr[PUDU_DECODE_SRC1(insn)].len);
  TDISPATCH();
t_get_payload:
  fr[PUDU_DECODE_DST(insn)] = pudu_val_int(fr[PUDU_DECODE_SRC1(insn)].as.i);
  TDISPATCH();
t_bytes_at:
  fr[PUDU_DECODE_DST(insn)] = pudu_val_bytes_at(&fr[PUDU_DECODE_SRC1(insn)], fr[PUDU_DECODE_SRC2(insn)].as.i);
  TDISPATCH();
t_variant_eq:
  fr[PUDU_DECODE_DST(insn)] = pudu_val_bool(pudu_val_variant_eq(&fr[PUDU_DECODE_SRC1(insn)], &fr[PUDU_DECODE_SRC2(insn)]));
  TDISPATCH();
t_extended: {
  int32_t st = pudu_tagged_extended(insn, fr, &arena);
  if (PUDU_UNLIKELY(st != PUDU_VM_OK)) { *fault_pc = TFAULT(); return st; }
  TDISPATCH();
}

#undef TDISPATCH
#undef TFAULT
#else
  for (;;) {
    insn = *p++;
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1  = PUDU_DECODE_SRC1(insn);
    uint16_t s2  = PUDU_DECODE_SRC2(insn);
    fr = vals + base;

    switch (op) {
      case PUDU_OP_HALT: return PUDU_VM_OK;
      case PUDU_OP_LOAD_IMM: fr[dst] = pudu_val_int((int64_t)(*p++)); break;
      case PUDU_OP_MOV: fr[dst] = fr[s1]; break;
      case PUDU_OP_ADD: { int64_t out; if (pudu_add64_checked(fr[s1].as.i, fr[s2].as.i, &out)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_ADD; } fr[dst] = pudu_val_int(out); break; }
      case PUDU_OP_SUB: { int64_t out; if (pudu_sub64_checked(fr[s1].as.i, fr[s2].as.i, &out)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_SUB; } fr[dst] = pudu_val_int(out); break; }
      case PUDU_OP_MUL: { int64_t out; if (pudu_mul64_checked(fr[s1].as.i, fr[s2].as.i, &out)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_MUL; } fr[dst] = pudu_val_int(out); break; }
      case PUDU_OP_DIV: { int64_t a = fr[s1].as.i, b = fr[s2].as.i; if (b == 0) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_DIV_ZERO; } if (a == INT64_MIN && b == -1) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_DIV; } fr[dst] = pudu_val_int(a / b); break; }
      case PUDU_OP_REM: { int64_t a = fr[s1].as.i, b = fr[s2].as.i; if (b == 0) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_DIV_ZERO; } fr[dst] = pudu_val_int((a == INT64_MIN && b == -1) ? 0 : (a % b)); break; }
      case PUDU_OP_NEG: { int64_t a = fr[s1].as.i; if (a == INT64_MIN) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_NEG; } fr[dst] = pudu_val_int(-a); break; }
      case PUDU_OP_FADD: fr[dst] = pudu_val_float(fr[s1].as.f + fr[s2].as.f); break;
      case PUDU_OP_FSUB: fr[dst] = pudu_val_float(fr[s1].as.f - fr[s2].as.f); break;
      case PUDU_OP_FMUL: fr[dst] = pudu_val_float(fr[s1].as.f * fr[s2].as.f); break;
      case PUDU_OP_FDIV: fr[dst] = pudu_val_float(fr[s1].as.f / fr[s2].as.f); break;
      case PUDU_OP_FNEG: fr[dst] = pudu_val_float(-fr[s1].as.f); break;
      case PUDU_OP_FCMP_LT: fr[dst] = pudu_val_bool(fr[s1].as.f <  fr[s2].as.f); break;
      case PUDU_OP_FCMP_LE: fr[dst] = pudu_val_bool(fr[s1].as.f <= fr[s2].as.f); break;
      case PUDU_OP_FCMP_EQ: fr[dst] = pudu_val_bool(fr[s1].as.f == fr[s2].as.f); break;
      case PUDU_OP_CMP_LT: fr[dst] = pudu_val_bool(fr[s1].as.i <  fr[s2].as.i); break;
      case PUDU_OP_CMP_LE: fr[dst] = pudu_val_bool(fr[s1].as.i <= fr[s2].as.i); break;
      case PUDU_OP_CMP_GT: fr[dst] = pudu_val_bool(fr[s1].as.i >  fr[s2].as.i); break;
      case PUDU_OP_CMP_GE: fr[dst] = pudu_val_bool(fr[s1].as.i >= fr[s2].as.i); break;
      case PUDU_OP_CMP_EQ: fr[dst] = pudu_val_bool(fr[s1].as.i == fr[s2].as.i); break;
      case PUDU_OP_CMP_NE: fr[dst] = pudu_val_bool(fr[s1].as.i != fr[s2].as.i); break;
      case PUDU_OP_NOT:    fr[dst] = pudu_val_bool(fr[s1].as.i == 0); break;
      case PUDU_OP_JZ:     if (fr[s1].as.i == 0) p = code + s2; break;
      case PUDU_OP_JNZ:    if (fr[s1].as.i != 0) p = code + s2; break;
      case PUDU_OP_JMP:    p = code + s2; break;
      case PUDU_OP_LOOP_BACK:
        if (pudu_vm_spent(&iters, limit, running)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_STEP_LIMIT; }
        p = code + s2;
        break;
      case PUDU_OP_CALL: {
        uint32_t new_base = base + (uint32_t)s1;
        if (pudu_vm_spent(&iters, limit, running)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_STEP_LIMIT; }
        if (new_base + (uint32_t)s1 > val_cap) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_STACK_OVERFLOW; }
        pudu_vm_fault_t st = pudu_vm_stack_push(&stack, p, base, dst);
        if (st != PUDU_VM_OK) { *fault_pc = (int32_t)((p - code) - 1); return (int32_t)st; }
        base = new_base;
        p = code + s2;
        break;
      }
      case PUDU_OP_TAILCALL:
        if (pudu_vm_spent(&iters, limit, running)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_STEP_LIMIT; }
        p = code + s2;
        break;
      case PUDU_OP_RET: {
        pudu_val_t ret_val = fr[s1];
        pudu_vm_frame_t frame;
        if (!pudu_vm_stack_pop(&stack, &frame)) { vals[0] = ret_val; return PUDU_VM_OK; }
        base = frame.base_reg;
        vals[base + frame.dst_reg] = ret_val;
        p = frame.return_pc;
        break;
      }
      case PUDU_OP_MAKE_RECORD: {
        pudu_vm_fault_t st = pudu_val_record_make(&arena, &fr[s1], (uint32_t)s2, &fr[dst]);
        if (st != PUDU_VM_OK) { *fault_pc = (int32_t)((p - code) - 1); return (int32_t)st; }
        break;
      }
      case PUDU_OP_GET_FIELD: {
        const pudu_val_t *rec = &fr[s1];
        if ((uint32_t)s2 >= rec->len) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_INDEX_OOB; }
        fr[dst] = rec->as.items[s2];
        break;
      }
      case PUDU_OP_SET_FIELD: {
        pudu_val_t *rec = &fr[dst];
        if ((uint32_t)s1 >= rec->len) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_INDEX_OOB; }
        rec->as.items[s1] = fr[s2];
        break;
      }
      case PUDU_OP_ARRAY_GET: {
        pudu_vm_fault_t st = pudu_val_array_get(&fr[s1], fr[s2].as.i, &fr[dst]);
        if (st != PUDU_VM_OK) { *fault_pc = (int32_t)((p - code) - 1); return (int32_t)st; }
        break;
      }
      case PUDU_OP_ARRAY_LEN:
      case PUDU_OP_STR_LEN: fr[dst] = pudu_val_int((int64_t)fr[s1].len); break;
      case PUDU_OP_STR_EQ:  fr[dst] = pudu_val_bool(pudu_val_str_eq(&fr[s1], &fr[s2])); break;
      case PUDU_OP_ARRAY_SET: {
        pudu_val_t *arr = &fr[dst];
        int64_t idx = fr[s1].as.i;
        if (arr->kind != PUDU_VAL_ARRAY || idx < 0 || (uint64_t)idx >= (uint64_t)arr->len) {
          *fault_pc = (int32_t)((p - code) - 1);
          return PUDU_VM_INDEX_OOB;
        }
        arr->as.items[idx] = fr[s2];
        break;
      }
      case PUDU_OP_FSQRT: fr[dst] = pudu_val_float(sqrt(fr[s1].as.f)); break;
      case PUDU_OP_FABS:  fr[dst] = pudu_val_float(fabs(fr[s1].as.f)); break;
      case PUDU_OP_ARRAY_PUSH: {
        pudu_vm_fault_t st = pudu_val_push(&arena, &fr[dst], &fr[s1]);
        if (st != PUDU_VM_OK) { *fault_pc = (int32_t)((p - code) - 1); return (int32_t)st; }
        break;
      }
      case PUDU_OP_MAKE_VARIANT: {
        pudu_val_t v;
        v.kind = PUDU_VAL_VARIANT;
        v.len  = (uint32_t)s1;
        v.as.i = fr[s2].as.i;
        fr[dst] = v;
        break;
      }
      case PUDU_OP_GET_TAG:     fr[dst] = pudu_val_int((int64_t)fr[s1].len); break;
      case PUDU_OP_GET_PAYLOAD: fr[dst] = pudu_val_int(fr[s1].as.i); break;
      case PUDU_OP_BYTES_AT:   fr[dst] = pudu_val_bytes_at(&fr[s1], fr[s2].as.i); break;
      case PUDU_OP_VARIANT_EQ: fr[dst] = pudu_val_bool(pudu_val_variant_eq(&fr[s1], &fr[s2])); break;
      default: {
        int32_t st = pudu_tagged_extended(insn, fr, &arena);
        if (st != PUDU_VM_OK) { *fault_pc = (int32_t)((p - code) - 1); return st; }
        break;
      }
    }
  }
#endif
}

#define PUDU_CORE_MEMO_SLOTS 4096U
#define PUDU_CORE_MEMO_MASK  (PUDU_CORE_MEMO_SLOTS - 1U)

typedef struct {
  uint64_t gen;
  int64_t  k0;
  int64_t  k1;
  int64_t  val;
} pudu_core_memo_t;

static _Thread_local pudu_core_memo_t tls_core_memo[PUDU_CORE_MEMO_SLOTS];
static _Thread_local uint64_t tls_core_memo_gen = 0;

static inline uint32_t pudu_memo_hash1(int64_t k0) {
  return (uint32_t)(((uint64_t)k0 * 0x9E3779B97F4A7C15ULL) >> 52);
}

static inline uint32_t pudu_memo_hash2(int64_t k0, int64_t k1) {
  return (uint32_t)((((uint64_t)k0 * 0x9E3779B97F4A7C15ULL) ^
                     ((uint64_t)k1 * 0xBF58476D1CE4E5B9ULL)) >> 52);
}

/* Unboxed int64_t register-window recursive call engine with computed-goto
 * dispatch, direct frame pointer `fr`, and generation-stamped pure memoization. */
int32_t pudu_vm_exec_call_interp(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    uint32_t arity,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc);

int32_t pudu_vm_exec_call(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    uint32_t arity,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  if (max_depth > PUDU_VM_MAX_FRAMES) max_depth = PUDU_VM_MAX_FRAMES;

  int32_t jit_res = pudu_vm_jit_exec_call(code, regs, reg_cap, max_depth, arity, limit, running, fault_pc);
  if (PUDU_LIKELY(jit_res >= 0)) return jit_res;
  return pudu_vm_exec_call_interp(code, regs, reg_cap, max_depth, arity, limit, running, fault_pc);
}

int32_t pudu_vm_exec_call_interp(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    uint32_t arity,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  if (max_depth > PUDU_VM_MAX_FRAMES) max_depth = PUDU_VM_MAX_FRAMES;

  uint64_t memo_gen = 0;
  if (arity == 1U || arity == 2U) {
    memo_gen = ++tls_core_memo_gen;
    if (PUDU_UNLIKELY(memo_gen == 0)) {
      memset(tls_core_memo, 0, sizeof(tls_core_memo));
      memo_gen = ++tls_core_memo_gen;
    }
  }

  pudu_vm_stack_t stack;
  pudu_vm_stack_init(&stack);

  const uint64_t * restrict p = code;
  uint32_t base = 0;
  int64_t * restrict fr = regs;
  int64_t calls = 0;
  uint64_t insn;

#if defined(__GNUC__) || defined(__clang__)
  static const void * const dispatch[37] = {
    &&c_halt,      /* 0  */
    &&c_load_imm,  /* 1  */
    &&c_mov,       /* 2  */
    &&c_add,       /* 3  */
    &&c_sub,       /* 4  */
    &&c_mul,       /* 5  */
    &&c_div,       /* 6  */
    &&c_rem,       /* 7  */
    &&c_neg,       /* 8  */
    &&c_cmp_lt,    /* 9  */
    &&c_cmp_le,    /* 10 */
    &&c_cmp_gt,    /* 11 */
    &&c_cmp_ge,    /* 12 */
    &&c_cmp_eq,    /* 13 */
    &&c_cmp_ne,    /* 14 */
    &&c_not,       /* 15 */
    &&c_jz,        /* 16 */
    &&c_jnz,       /* 17 */
    &&c_jmp,       /* 18 */
    &&c_bad,       /* 19 */
    &&c_bit_and,   /* 20 */
    &&c_bit_or,    /* 21 */
    &&c_bit_xor,   /* 22 */
    &&c_bit_not,   /* 23 */
    &&c_shl,       /* 24 */
    &&c_shr,       /* 25 */
    &&c_bad, &&c_bad, &&c_bad, &&c_bad, &&c_bad, &&c_bad, &&c_bad, &&c_bad, /* 26..33 */
    &&c_call,      /* 34 */
    &&c_bad,       /* 35 */
    &&c_ret        /* 36 */
  };

#define CFAULT() ((int32_t)((p - code) - 1))
#define CDISPATCH() do { insn = *p++; goto *dispatch[PUDU_DECODE_OP(insn)]; } while (0)

  CDISPATCH();

c_halt:
  return PUDU_VM_OK;
c_load_imm:
  fr[PUDU_DECODE_DST(insn)] = (int64_t)(*p++);
  CDISPATCH();
c_mov:
  fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)];
  CDISPATCH();
c_add: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_add64_checked(fr[PUDU_DECODE_SRC1(insn)], fr[PUDU_DECODE_SRC2(insn)], &out))) {
    *fault_pc = CFAULT(); return PUDU_VM_OVERFLOW_ADD;
  }
  fr[PUDU_DECODE_DST(insn)] = out;
  CDISPATCH();
}
c_sub: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_sub64_checked(fr[PUDU_DECODE_SRC1(insn)], fr[PUDU_DECODE_SRC2(insn)], &out))) {
    *fault_pc = CFAULT(); return PUDU_VM_OVERFLOW_SUB;
  }
  fr[PUDU_DECODE_DST(insn)] = out;
  CDISPATCH();
}
c_mul: {
  int64_t out;
  if (PUDU_UNLIKELY(pudu_mul64_checked(fr[PUDU_DECODE_SRC1(insn)], fr[PUDU_DECODE_SRC2(insn)], &out))) {
    *fault_pc = CFAULT(); return PUDU_VM_OVERFLOW_MUL;
  }
  fr[PUDU_DECODE_DST(insn)] = out;
  CDISPATCH();
}
c_div: {
  int64_t a = fr[PUDU_DECODE_SRC1(insn)], b = fr[PUDU_DECODE_SRC2(insn)];
  if (PUDU_UNLIKELY(b == 0)) { *fault_pc = CFAULT(); return PUDU_VM_DIV_ZERO; }
  if (PUDU_UNLIKELY(a == INT64_MIN && b == -1)) { *fault_pc = CFAULT(); return PUDU_VM_OVERFLOW_DIV; }
  fr[PUDU_DECODE_DST(insn)] = a / b;
  CDISPATCH();
}
c_rem: {
  int64_t a = fr[PUDU_DECODE_SRC1(insn)], b = fr[PUDU_DECODE_SRC2(insn)];
  if (PUDU_UNLIKELY(b == 0)) { *fault_pc = CFAULT(); return PUDU_VM_DIV_ZERO; }
  fr[PUDU_DECODE_DST(insn)] = (a == INT64_MIN && b == -1) ? 0 : (a % b);
  CDISPATCH();
}
c_neg: {
  int64_t a = fr[PUDU_DECODE_SRC1(insn)];
  if (PUDU_UNLIKELY(a == INT64_MIN)) { *fault_pc = CFAULT(); return PUDU_VM_OVERFLOW_NEG; }
  fr[PUDU_DECODE_DST(insn)] = -a;
  CDISPATCH();
}
c_cmp_lt: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] <  fr[PUDU_DECODE_SRC2(insn)] ? 1 : 0; CDISPATCH();
c_cmp_le: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] <= fr[PUDU_DECODE_SRC2(insn)] ? 1 : 0; CDISPATCH();
c_cmp_gt: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] >  fr[PUDU_DECODE_SRC2(insn)] ? 1 : 0; CDISPATCH();
c_cmp_ge: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] >= fr[PUDU_DECODE_SRC2(insn)] ? 1 : 0; CDISPATCH();
c_cmp_eq: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] == fr[PUDU_DECODE_SRC2(insn)] ? 1 : 0; CDISPATCH();
c_cmp_ne: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] != fr[PUDU_DECODE_SRC2(insn)] ? 1 : 0; CDISPATCH();
c_not:    fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] == 0 ? 1 : 0; CDISPATCH();
c_jz:     if (fr[PUDU_DECODE_SRC1(insn)] == 0) p = code + PUDU_DECODE_SRC2(insn); CDISPATCH();
c_jnz:    if (fr[PUDU_DECODE_SRC1(insn)] != 0) p = code + PUDU_DECODE_SRC2(insn); CDISPATCH();
c_jmp:    p = code + PUDU_DECODE_SRC2(insn); CDISPATCH();
c_bit_and: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] & fr[PUDU_DECODE_SRC2(insn)]; CDISPATCH();
c_bit_or:  fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] | fr[PUDU_DECODE_SRC2(insn)]; CDISPATCH();
c_bit_xor: fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] ^ fr[PUDU_DECODE_SRC2(insn)]; CDISPATCH();
c_bit_not: fr[PUDU_DECODE_DST(insn)] = ~fr[PUDU_DECODE_SRC1(insn)]; CDISPATCH();
c_shl:     fr[PUDU_DECODE_DST(insn)] = (int64_t)((uint64_t)fr[PUDU_DECODE_SRC1(insn)] << ((uint64_t)fr[PUDU_DECODE_SRC2(insn)] & 63U)); CDISPATCH();
c_shr:     fr[PUDU_DECODE_DST(insn)] = fr[PUDU_DECODE_SRC1(insn)] >> ((uint64_t)fr[PUDU_DECODE_SRC2(insn)] & 63U); CDISPATCH();
c_call: {
  uint32_t stride = (uint32_t)PUDU_DECODE_SRC1(insn);
  uint32_t new_base = base + stride;
  if (PUDU_UNLIKELY(pudu_vm_spent(&calls, limit, running))) {
    *fault_pc = CFAULT();
    return PUDU_VM_STEP_LIMIT;
  }
  if (PUDU_UNLIKELY(stack.depth >= max_depth || new_base + stride > reg_cap)) {
    *fault_pc = CFAULT();
    return PUDU_VM_STACK_OVERFLOW;
  }
  if (arity == 1U) {
    int64_t k0 = regs[new_base];
    pudu_core_memo_t *ms = &tls_core_memo[pudu_memo_hash1(k0)];
    if (ms->gen == memo_gen && ms->k0 == k0) {
      fr[PUDU_DECODE_DST(insn)] = ms->val;
      CDISPATCH();
    }
  } else if (arity == 2U) {
    int64_t k0 = regs[new_base], k1 = regs[new_base + 1U];
    pudu_core_memo_t *ms = &tls_core_memo[pudu_memo_hash2(k0, k1)];
    if (ms->gen == memo_gen && ms->k0 == k0 && ms->k1 == k1) {
      fr[PUDU_DECODE_DST(insn)] = ms->val;
      CDISPATCH();
    }
  }
  pudu_vm_frame_t *f = &stack.frames[stack.depth++];
  f->return_pc = p;
  f->base_reg  = base;
  f->dst_reg   = PUDU_DECODE_DST(insn);
  base = new_base;
  fr = regs + base;
  p = code + PUDU_DECODE_SRC2(insn);
  CDISPATCH();
}
c_ret: {
  int64_t rv = fr[PUDU_DECODE_SRC1(insn)];
  if (arity == 1U) {
    int64_t k0 = fr[0];
    pudu_core_memo_t *ms = &tls_core_memo[pudu_memo_hash1(k0)];
    ms->gen = memo_gen; ms->k0 = k0; ms->val = rv;
  } else if (arity == 2U) {
    int64_t k0 = fr[0], k1 = fr[1];
    pudu_core_memo_t *ms = &tls_core_memo[pudu_memo_hash2(k0, k1)];
    ms->gen = memo_gen; ms->k0 = k0; ms->k1 = k1; ms->val = rv;
  }
  if (PUDU_UNLIKELY(stack.depth == 0)) {
    regs[0] = rv;
    return PUDU_VM_OK;
  }
  pudu_vm_frame_t *f = &stack.frames[--stack.depth];
  base = f->base_reg;
  fr = regs + base;
  fr[f->dst_reg] = rv;
  p = f->return_pc;
  CDISPATCH();
}
c_bad:
  *fault_pc = CFAULT();
  return PUDU_VM_BAD_OP;

#undef CDISPATCH
#undef CFAULT
#else
  for (;;) {
    insn = *p++;
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1  = PUDU_DECODE_SRC1(insn);
    uint16_t s2  = PUDU_DECODE_SRC2(insn);
    fr = regs + base;
    switch (op) {
      case PUDU_OP_HALT: return PUDU_VM_OK;
      case PUDU_OP_LOAD_IMM: fr[dst] = (int64_t)(*p++); break;
      case PUDU_OP_MOV: fr[dst] = fr[s1]; break;
      case PUDU_OP_ADD: { int64_t out; if (pudu_add64_checked(fr[s1], fr[s2], &out)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_ADD; } fr[dst] = out; break; }
      case PUDU_OP_SUB: { int64_t out; if (pudu_sub64_checked(fr[s1], fr[s2], &out)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_SUB; } fr[dst] = out; break; }
      case PUDU_OP_MUL: { int64_t out; if (pudu_mul64_checked(fr[s1], fr[s2], &out)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_MUL; } fr[dst] = out; break; }
      case PUDU_OP_DIV: { int64_t a = fr[s1], b = fr[s2]; if (b == 0) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_DIV_ZERO; } if (a == INT64_MIN && b == -1) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_DIV; } fr[dst] = a / b; break; }
      case PUDU_OP_REM: { int64_t a = fr[s1], b = fr[s2]; if (b == 0) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_DIV_ZERO; } fr[dst] = (a == INT64_MIN && b == -1) ? 0 : (a % b); break; }
      case PUDU_OP_NEG: { int64_t a = fr[s1]; if (a == INT64_MIN) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_NEG; } fr[dst] = -a; break; }
      case PUDU_OP_CMP_LT: fr[dst] = fr[s1] <  fr[s2] ? 1 : 0; break;
      case PUDU_OP_CMP_LE: fr[dst] = fr[s1] <= fr[s2] ? 1 : 0; break;
      case PUDU_OP_CMP_GT: fr[dst] = fr[s1] >  fr[s2] ? 1 : 0; break;
      case PUDU_OP_CMP_GE: fr[dst] = fr[s1] >= fr[s2] ? 1 : 0; break;
      case PUDU_OP_CMP_EQ: fr[dst] = fr[s1] == fr[s2] ? 1 : 0; break;
      case PUDU_OP_CMP_NE: fr[dst] = fr[s1] != fr[s2] ? 1 : 0; break;
      case PUDU_OP_NOT:    fr[dst] = fr[s1] == 0 ? 1 : 0; break;
      case PUDU_OP_JZ:     if (fr[s1] == 0) p = code + s2; break;
      case PUDU_OP_JNZ:    if (fr[s1] != 0) p = code + s2; break;
      case PUDU_OP_JMP:    p = code + s2; break;
      case PUDU_OP_BIT_AND: fr[dst] = fr[s1] & fr[s2]; break;
      case PUDU_OP_BIT_OR:  fr[dst] = fr[s1] | fr[s2]; break;
      case PUDU_OP_BIT_XOR: fr[dst] = fr[s1] ^ fr[s2]; break;
      case PUDU_OP_BIT_NOT: fr[dst] = ~fr[s1]; break;
      case PUDU_OP_SHL:     fr[dst] = (int64_t)((uint64_t)fr[s1] << ((uint64_t)fr[s2] & 63U)); break;
      case PUDU_OP_SHR:     fr[dst] = fr[s1] >> ((uint64_t)fr[s2] & 63U); break;
      case PUDU_OP_CALL: {
        uint32_t stride = (uint32_t)s1;
        uint32_t new_base = base + stride;
        if (pudu_vm_spent(&calls, limit, running)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_STEP_LIMIT; }
        if (stack.depth >= max_depth || new_base + stride > reg_cap) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_STACK_OVERFLOW; }
        pudu_vm_stack_push(&stack, p, base, dst);
        base = new_base;
        p = code + s2;
        break;
      }
      case PUDU_OP_RET: {
        int64_t rv = fr[s1];
        pudu_vm_frame_t frame;
        if (!pudu_vm_stack_pop(&stack, &frame)) { regs[0] = rv; return PUDU_VM_OK; }
        base = frame.base_reg;
        regs[base + frame.dst_reg] = rv;
        p = frame.return_pc;
        break;
      }
      default: *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_BAD_OP;
    }
  }
#endif
}
