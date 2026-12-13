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
#include "pudu_vm_frames.h"
#include "pudu_vm_isa.h"
#include "pudu_vm_ops.h"
#include "pudu_vm_value.h"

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
  if (PUDU_UNLIKELY(limit >= 0 && ++iters > limit)) {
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
        if (limit >= 0 && ++iters > limit) { *fault_pc = (int32_t)(pc - 1); return PUDU_VM_STEP_LIMIT; }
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

int32_t pudu_vm_exec_tagged(
    const uint64_t * restrict code,
    pudu_val_t * restrict vals,
    uint32_t val_cap,
    uint8_t * restrict arena_buf,
    size_t arena_cap,
    int64_t limit,
    int32_t * restrict fault_pc)
{
  pudu_arena_t arena;
  pudu_vm_stack_t stack;
  pudu_arena_init(&arena, arena_buf, arena_cap);
  pudu_vm_stack_init(&stack);

  const uint64_t * restrict p = code;
  uint32_t base = 0;
  int64_t iters = 0;

  for (;;) {
    uint64_t insn = *p++;
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1  = PUDU_DECODE_SRC1(insn);
    uint16_t s2  = PUDU_DECODE_SRC2(insn);

    switch (op) {
      case PUDU_OP_HALT:
        return PUDU_VM_OK;
      case PUDU_OP_LOAD_IMM:
        vals[base + dst] = pudu_val_int((int64_t)(*p++));
        break;
      case PUDU_OP_MOV:
        vals[base + dst] = vals[base + s1];
        break;
      case PUDU_OP_ADD: {
        int64_t out;
        if (PUDU_UNLIKELY(pudu_add64_checked(vals[base + s1].as.i, vals[base + s2].as.i, &out))) {
          *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_ADD;
        }
        vals[base + dst] = pudu_val_int(out);
        break;
      }
      case PUDU_OP_SUB: {
        int64_t out;
        if (PUDU_UNLIKELY(pudu_sub64_checked(vals[base + s1].as.i, vals[base + s2].as.i, &out))) {
          *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_SUB;
        }
        vals[base + dst] = pudu_val_int(out);
        break;
      }
      case PUDU_OP_MUL: {
        int64_t out;
        if (PUDU_UNLIKELY(pudu_mul64_checked(vals[base + s1].as.i, vals[base + s2].as.i, &out))) {
          *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_MUL;
        }
        vals[base + dst] = pudu_val_int(out);
        break;
      }
      case PUDU_OP_DIV: {
        int64_t a = vals[base + s1].as.i, b = vals[base + s2].as.i;
        if (PUDU_UNLIKELY(b == 0)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_DIV_ZERO; }
        if (PUDU_UNLIKELY(a == INT64_MIN && b == -1)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_DIV; }
        vals[base + dst] = pudu_val_int(a / b);
        break;
      }
      case PUDU_OP_REM: {
        int64_t a = vals[base + s1].as.i, b = vals[base + s2].as.i;
        if (PUDU_UNLIKELY(b == 0)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_DIV_ZERO; }
        vals[base + dst] = pudu_val_int((a == INT64_MIN && b == -1) ? 0 : (a % b));
        break;
      }
      case PUDU_OP_NEG: {
        int64_t a = vals[base + s1].as.i;
        if (PUDU_UNLIKELY(a == INT64_MIN)) { *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_OVERFLOW_NEG; }
        vals[base + dst] = pudu_val_int(-a);
        break;
      }
      case PUDU_OP_FADD: vals[base + dst] = pudu_val_float(vals[base + s1].as.f + vals[base + s2].as.f); break;
      case PUDU_OP_FSUB: vals[base + dst] = pudu_val_float(vals[base + s1].as.f - vals[base + s2].as.f); break;
      case PUDU_OP_FMUL: vals[base + dst] = pudu_val_float(vals[base + s1].as.f * vals[base + s2].as.f); break;
      case PUDU_OP_FDIV: vals[base + dst] = pudu_val_float(vals[base + s1].as.f / vals[base + s2].as.f); break;
      case PUDU_OP_FNEG: vals[base + dst] = pudu_val_float(-vals[base + s1].as.f); break;
      case PUDU_OP_FCMP_LT: vals[base + dst] = pudu_val_bool(vals[base + s1].as.f <  vals[base + s2].as.f); break;
      case PUDU_OP_FCMP_LE: vals[base + dst] = pudu_val_bool(vals[base + s1].as.f <= vals[base + s2].as.f); break;
      case PUDU_OP_FCMP_EQ: vals[base + dst] = pudu_val_bool(vals[base + s1].as.f == vals[base + s2].as.f); break;
      case PUDU_OP_CMP_LT: vals[base + dst] = pudu_val_bool(vals[base + s1].as.i <  vals[base + s2].as.i); break;
      case PUDU_OP_CMP_LE: vals[base + dst] = pudu_val_bool(vals[base + s1].as.i <= vals[base + s2].as.i); break;
      case PUDU_OP_CMP_GT: vals[base + dst] = pudu_val_bool(vals[base + s1].as.i >  vals[base + s2].as.i); break;
      case PUDU_OP_CMP_GE: vals[base + dst] = pudu_val_bool(vals[base + s1].as.i >= vals[base + s2].as.i); break;
      case PUDU_OP_CMP_EQ: vals[base + dst] = pudu_val_bool(vals[base + s1].as.i == vals[base + s2].as.i); break;
      case PUDU_OP_CMP_NE: vals[base + dst] = pudu_val_bool(vals[base + s1].as.i != vals[base + s2].as.i); break;
      case PUDU_OP_NOT:    vals[base + dst] = pudu_val_bool(vals[base + s1].as.i == 0); break;
      case PUDU_OP_JZ:     if (vals[base + s1].as.i == 0) p = code + s2; break;
      case PUDU_OP_JNZ:    if (vals[base + s1].as.i != 0) p = code + s2; break;
      case PUDU_OP_JMP:    p = code + s2; break;
      case PUDU_OP_LOOP_BACK:
        if (PUDU_UNLIKELY(limit >= 0 && ++iters > limit)) {
          *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_STEP_LIMIT;
        }
        p = code + s2;
        break;
      case PUDU_OP_CALL: {
        uint32_t new_base = base + (uint32_t)s1;
        if (PUDU_UNLIKELY(new_base >= val_cap)) {
          *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_STACK_OVERFLOW;
        }
        pudu_vm_fault_t st = pudu_vm_stack_push(&stack, p, base, dst);
        if (PUDU_UNLIKELY(st != PUDU_VM_OK)) {
          *fault_pc = (int32_t)((p - code) - 1); return (int32_t)st;
        }
        base = new_base;
        p = code + s2;
        break;
      }
      case PUDU_OP_TAILCALL:
        p = code + s2;
        break;
      case PUDU_OP_RET: {
        pudu_val_t ret_val = vals[base + s1];
        pudu_vm_frame_t frame;
        if (!pudu_vm_stack_pop(&stack, &frame)) {
          vals[0] = ret_val;
          return PUDU_VM_OK;
        }
        base = frame.base_reg;
        vals[base + frame.dst_reg] = ret_val;
        p = frame.return_pc;
        break;
      }
      case PUDU_OP_MAKE_RECORD: {
        pudu_vm_fault_t st = pudu_val_record_make(&arena, &vals[base + s1], (uint32_t)s2, &vals[base + dst]);
        if (PUDU_UNLIKELY(st != PUDU_VM_OK)) {
          *fault_pc = (int32_t)((p - code) - 1); return (int32_t)st;
        }
        break;
      }
      case PUDU_OP_GET_FIELD: {
        const pudu_val_t *rec = &vals[base + s1];
        if (PUDU_UNLIKELY((uint32_t)s2 >= rec->len)) {
          *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_INDEX_OOB;
        }
        vals[base + dst] = rec->as.items[s2];
        break;
      }
      case PUDU_OP_SET_FIELD: {
        pudu_val_t *rec = &vals[base + dst];
        if (PUDU_UNLIKELY((uint32_t)s1 >= rec->len)) {
          *fault_pc = (int32_t)((p - code) - 1); return PUDU_VM_INDEX_OOB;
        }
        rec->as.items[s1] = vals[base + s2];
        break;
      }
      case PUDU_OP_ARRAY_GET: {
        pudu_vm_fault_t st = pudu_val_array_get(&vals[base + s1], vals[base + s2].as.i, &vals[base + dst]);
        if (PUDU_UNLIKELY(st != PUDU_VM_OK)) {
          *fault_pc = (int32_t)((p - code) - 1); return (int32_t)st;
        }
        break;
      }
      case PUDU_OP_ARRAY_LEN:
      case PUDU_OP_STR_LEN:
        vals[base + dst] = pudu_val_int((int64_t)vals[base + s1].len);
        break;
      case PUDU_OP_STR_EQ:
        vals[base + dst] = pudu_val_bool(pudu_val_str_eq(&vals[base + s1], &vals[base + s2]));
        break;
      default:
        *fault_pc = (int32_t)((p - code) - 1);
        return PUDU_VM_BAD_OP;
    }
  }
}

/* Unboxed int64_t register-window recursive call engine with computed-goto
 * dispatch and direct frame pointer `fr` held in a hardware register. */
int32_t pudu_vm_exec_call(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    int32_t * restrict fault_pc)
{
  pudu_vm_stack_t stack;
  pudu_vm_stack_init(&stack);
  if (max_depth > PUDU_VM_MAX_FRAMES) max_depth = PUDU_VM_MAX_FRAMES;

  const uint64_t * restrict p = code;
  uint32_t base = 0;
  int64_t * restrict fr = regs;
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
  if (PUDU_UNLIKELY(stack.depth >= max_depth || new_base + stride > reg_cap)) {
    *fault_pc = CFAULT();
    return PUDU_VM_STACK_OVERFLOW;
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
