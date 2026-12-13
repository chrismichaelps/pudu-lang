/*
 * pudu_vm.c — Computed-goto C11 register bytecode VM for proven pure integer
 * loop regions inside the Pudu interpreter.
 *
 * Instruction layout (64-bit word):
 *   bits  0.. 7 : opcode (0..19)
 *   bits  8..23 : dst    (uint16_t register index)
 *   bits 24..39 : src1   (uint16_t register index)
 *   bits 40..55 : src2   (uint16_t register index or jump target PC)
 *
 * OP_LOAD_IMM (1) consumes the next 64-bit word as a signed int64_t immediate.
 */

#include <limits.h>
#include <stdint.h>

enum {
  PUDU_VM_OK           = 0,
  PUDU_VM_DIV_ZERO     = 1,
  PUDU_VM_OVERFLOW_ADD = 2,
  PUDU_VM_OVERFLOW_SUB = 3,
  PUDU_VM_OVERFLOW_MUL = 4,
  PUDU_VM_OVERFLOW_DIV = 5,
  PUDU_VM_OVERFLOW_NEG = 6,
  PUDU_VM_STEP_LIMIT   = 7
};

#define DECODE_OP(w)   ((uint8_t)((w) & 0xFFU))
#define DECODE_DST(w)  ((uint16_t)(((w) >> 8) & 0xFFFFU))
#define DECODE_SRC1(w) ((uint16_t)(((w) >> 24) & 0xFFFFU))
#define DECODE_SRC2(w) ((uint16_t)(((w) >> 40) & 0xFFFFU))

static inline int add64_checked(int64_t a, int64_t b, int64_t *out) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_add_overflow(a, b, out);
#else
  uint64_t ua = (uint64_t)a, ub = (uint64_t)b, ur = ua + ub;
  *out = (int64_t)ur;
  return (int)((~(ua ^ ub) & (ua ^ ur)) >> 63);
#endif
}

static inline int sub64_checked(int64_t a, int64_t b, int64_t *out) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_sub_overflow(a, b, out);
#else
  uint64_t ua = (uint64_t)a, ub = (uint64_t)b, ur = ua - ub;
  *out = (int64_t)ur;
  return (int)(((ua ^ ub) & (ua ^ ur)) >> 63);
#endif
}

static inline int mul64_checked(int64_t a, int64_t b, int64_t *out) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_mul_overflow(a, b, out);
#else
  if (a == 0 || b == 0) { *out = 0; return 0; }
  if (a == INT64_MIN && b == -1) return 1;
  if (b == INT64_MIN && a == -1) return 1;
  int64_t p = (int64_t)((uint64_t)a * (uint64_t)b);
  if (p / b != a) return 1;
  *out = p;
  return 0;
#endif
}

int32_t pudu_vm_exec(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    int32_t * restrict fault_pc)
{
  int64_t iters = 0;
  uint64_t insn;

#if defined(__GNUC__) || defined(__clang__)
  const uint64_t * restrict p = code;
  static const void * const dispatch[20] = {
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
    &&op_loop_back  /* 19 */
  };

#define FAULT_PC() ((int32_t)((p - code) - 1))
#define DISPATCH() do { insn = *p++; goto *dispatch[DECODE_OP(insn)]; } while (0)

  DISPATCH();

op_halt:
  return PUDU_VM_OK;

op_load_imm:
  regs[DECODE_DST(insn)] = (int64_t)(*p++);
  DISPATCH();

op_mov:
  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)];
  DISPATCH();

op_add: {
  int64_t out;
  if (__builtin_expect(add64_checked(regs[DECODE_SRC1(insn)], regs[DECODE_SRC2(insn)], &out), 0)) {
    *fault_pc = FAULT_PC();
    return PUDU_VM_OVERFLOW_ADD;
  }
  regs[DECODE_DST(insn)] = out;
  DISPATCH();
}

op_sub: {
  int64_t out;
  if (__builtin_expect(sub64_checked(regs[DECODE_SRC1(insn)], regs[DECODE_SRC2(insn)], &out), 0)) {
    *fault_pc = FAULT_PC();
    return PUDU_VM_OVERFLOW_SUB;
  }
  regs[DECODE_DST(insn)] = out;
  DISPATCH();
}

op_mul: {
  int64_t out;
  if (__builtin_expect(mul64_checked(regs[DECODE_SRC1(insn)], regs[DECODE_SRC2(insn)], &out), 0)) {
    *fault_pc = FAULT_PC();
    return PUDU_VM_OVERFLOW_MUL;
  }
  regs[DECODE_DST(insn)] = out;
  DISPATCH();
}

op_div: {
  int64_t a = regs[DECODE_SRC1(insn)];
  int64_t b = regs[DECODE_SRC2(insn)];
  if (__builtin_expect(b == 0, 0)) { *fault_pc = FAULT_PC(); return PUDU_VM_DIV_ZERO; }
  if (__builtin_expect(a == INT64_MIN && b == -1, 0)) { *fault_pc = FAULT_PC(); return PUDU_VM_OVERFLOW_DIV; }
  regs[DECODE_DST(insn)] = a / b;
  DISPATCH();
}

op_rem: {
  int64_t a = regs[DECODE_SRC1(insn)];
  int64_t b = regs[DECODE_SRC2(insn)];
  if (__builtin_expect(b == 0, 0)) { *fault_pc = FAULT_PC(); return PUDU_VM_DIV_ZERO; }
  regs[DECODE_DST(insn)] = (a == INT64_MIN && b == -1) ? 0 : (a % b);
  DISPATCH();
}

op_neg: {
  int64_t a = regs[DECODE_SRC1(insn)];
  if (__builtin_expect(a == INT64_MIN, 0)) { *fault_pc = FAULT_PC(); return PUDU_VM_OVERFLOW_NEG; }
  regs[DECODE_DST(insn)] = -a;
  DISPATCH();
}

op_cmp_lt:
  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] < regs[DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_le:
  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] <= regs[DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_gt:
  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] > regs[DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_ge:
  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] >= regs[DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_eq:
  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] == regs[DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_cmp_ne:
  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] != regs[DECODE_SRC2(insn)] ? 1 : 0;
  DISPATCH();

op_not:
  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] == 0 ? 1 : 0;
  DISPATCH();

op_jz:
  if (regs[DECODE_SRC1(insn)] == 0) p = code + DECODE_SRC2(insn);
  DISPATCH();

op_jnz:
  if (regs[DECODE_SRC1(insn)] != 0) p = code + DECODE_SRC2(insn);
  DISPATCH();

op_jmp:
  p = code + DECODE_SRC2(insn);
  DISPATCH();

op_loop_back:
  if (__builtin_expect(limit >= 0 && ++iters > limit, 0)) {
    *fault_pc = FAULT_PC();
    return PUDU_VM_STEP_LIMIT;
  }
  p = code + DECODE_SRC2(insn);
  DISPATCH();

#undef DISPATCH
#undef FAULT_PC
#else
  uint32_t pc = 0;
  for (;;) {
    insn = code[pc++];
    switch (DECODE_OP(insn)) {
      case 0: return PUDU_VM_OK;
      case 1: regs[DECODE_DST(insn)] = (int64_t)code[pc++]; break;
      case 2: regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)]; break;
      case 3: {
        int64_t out;
        if (add64_checked(regs[DECODE_SRC1(insn)], regs[DECODE_SRC2(insn)], &out)) {
          *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_ADD;
        }
        regs[DECODE_DST(insn)] = out;
        break;
      }
      case 4: {
        int64_t out;
        if (sub64_checked(regs[DECODE_SRC1(insn)], regs[DECODE_SRC2(insn)], &out)) {
          *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_SUB;
        }
        regs[DECODE_DST(insn)] = out;
        break;
      }
      case 5: {
        int64_t out;
        if (mul64_checked(regs[DECODE_SRC1(insn)], regs[DECODE_SRC2(insn)], &out)) {
          *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_MUL;
        }
        regs[DECODE_DST(insn)] = out;
        break;
      }
      case 6: {
        int64_t a = regs[DECODE_SRC1(insn)], b = regs[DECODE_SRC2(insn)];
        if (b == 0) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_DIV_ZERO; }
        if (a == INT64_MIN && b == -1) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_DIV; }
        regs[DECODE_DST(insn)] = a / b;
        break;
      }
      case 7: {
        int64_t a = regs[DECODE_SRC1(insn)], b = regs[DECODE_SRC2(insn)];
        if (b == 0) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_DIV_ZERO; }
        regs[DECODE_DST(insn)] = (a == INT64_MIN && b == -1) ? 0 : (a % b);
        break;
      }
      case 8: {
        int64_t a = regs[DECODE_SRC1(insn)];
        if (a == INT64_MIN) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_OVERFLOW_NEG; }
        regs[DECODE_DST(insn)] = -a;
        break;
      }
      case 9:  regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] <  regs[DECODE_SRC2(insn)] ? 1 : 0; break;
      case 10: regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] <= regs[DECODE_SRC2(insn)] ? 1 : 0; break;
      case 11: regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] >  regs[DECODE_SRC2(insn)] ? 1 : 0; break;
      case 12: regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] >= regs[DECODE_SRC2(insn)] ? 1 : 0; break;
      case 13: regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] == regs[DECODE_SRC2(insn)] ? 1 : 0; break;
      case 14: regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] != regs[DECODE_SRC2(insn)] ? 1 : 0; break;
      case 15: regs[DECODE_DST(insn)] = regs[DECODE_SRC1(insn)] == 0 ? 1 : 0; break;
      case 16: if (regs[DECODE_SRC1(insn)] == 0) pc = DECODE_SRC2(insn); break;
      case 17: if (regs[DECODE_SRC1(insn)] != 0) pc = DECODE_SRC2(insn); break;
      case 18: pc = DECODE_SRC2(insn); break;
      case 19:
        if (limit >= 0 && ++iters > limit) {
          *fault_pc = (int32_t)(pc - 1); return PUDU_VM_STEP_LIMIT;
        }
        pc = DECODE_SRC2(insn);
        break;
      default: return PUDU_VM_OK;
    }
  }
#endif
}
