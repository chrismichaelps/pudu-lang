/*
 * Layer 2: pudu_vm_jit_tagged.h — AArch64 code for each instruction of a
 * region of tagged values, and for the region.
 *
 * Included by pudu_vm_jit.c, whose buffer and code cache it uses.
 *
 * Dependencies: Layer 2 (pudu_vm_jit_slots.h).
 */

#ifndef PUDU_VM_JIT_TAGGED_H
#define PUDU_VM_JIT_TAGGED_H

#include "pudu_vm_jit_real.h"
#include "pudu_vm_jit_slots.h"

static void tag_text_eq(tag_gen_t *g, uint16_t dst, uint16_t s1, uint16_t s2) {
  jit_emit_t *e = &g->e;
  uint8_t rd = tag_word_out(g, dst, 28);
  uint32_t differ[3], same[3];
  tag_op(g, a64_ldr_w_len_x19_t(16, s1));
  tag_op(g, a64_ldr_w_len_x19_t(17, s2));
  tag_op(g, a64_cmp(16, 17));
  differ[0] = e->len; tag_op(g, 0);
  same[0] = e->len; tag_op(g, 0);
  tag_op(g, a64_mov_reg(27, 16));
  tag_op(g, a64_ldr_x_x19_t(16, s1));
  tag_op(g, a64_ldr_x_x19_t(17, s2));
  tag_op(g, a64_cmp(16, 17));
  same[1] = e->len; tag_op(g, 0);
  uint32_t words = e->len;   /* eight bytes a turn, then one */
  tag_op(g, a64_cmp_imm(27, 8));
  uint32_t few = e->len; tag_op(g, 0);
  tag_op(g, 0xF840861CU);   /* LDR x28, [x16], #8 */
  tag_op(g, 0xF840863EU);   /* LDR x30, [x17], #8 */
  tag_op(g, a64_cmp(28, 30));
  differ[1] = e->len; tag_op(g, 0);
  tag_op(g, a64_sub_imm(27, 27, 8));
  tag_op(g, a64_b((int32_t)(words - e->len)));
  tag_point(g, few, 0x54000000U | IS_LO, e->len);
  same[2] = e->len; tag_op(g, 0);
  uint32_t bytes = e->len;
  tag_op(g, 0x3840161CU);   /* LDRB w28, [x16], #1 */
  tag_op(g, 0x3840163EU);   /* LDRB w30, [x17], #1 */
  tag_op(g, a64_cmp(28, 30));
  differ[2] = e->len; tag_op(g, 0);
  tag_op(g, 0xF100077BU);   /* SUBS x27, x27, #1 */
  tag_op(g, a64_b_cond(IS_NE, (int32_t)(bytes - e->len)));
  tag_point(g, same[0], 0xB4000000U | 16U, e->len);
  tag_point(g, same[1], 0x54000000U | IS_EQ, e->len);
  tag_point(g, same[2], 0xB4000000U | 27U, e->len);
  tag_op(g, a64_movz(rd, 1, 0));
  uint32_t over = e->len; tag_op(g, 0);
  for (int i = 0; i < 3; i++) tag_point(g, differ[i], 0x54000000U | IS_NE, e->len);
  tag_op(g, a64_movz(rd, 0, 0));
  tag_point(g, over, 0x14000000U, e->len);
  tag_word_done(g, dst, rd);
}

/* A comparison's answer, or the branch right after that alone reads it. */
static uint32_t tag_answer(tag_gen_t *g, const uint64_t *code, uint32_t pc, uint16_t dst, uint8_t cond) {
  if (plan_joins(&g->plan, code, pc)) {
    uint64_t next = code[pc + 1U];
    uint8_t op = PUDU_DECODE_OP(next);
    g->patches[g->patch_count++] =
      (jit_patch_t){ g->e.len, PUDU_DECODE_SRC2(next), 4, op == PUDU_OP_JZ ? (uint8_t)(cond ^ 1U) : cond };
    tag_op(g, 0);
    return 2U;
  }
  uint8_t rd = tag_word_out(g, dst, 28);
  tag_op(g, a64_cset(rd, cond));
  tag_word_done(g, dst, rd);
  return 1U;
}

static void tag_enter(tag_gen_t *g) {
  tag_op(g, 0xA9BF7BFDU); /* STP x29, x30, [sp, #-16]! */
  tag_op(g, 0xA9BF53F3U); /* STP x19, x20, [sp, #-16]! */
  tag_op(g, 0xA9BF5BF5U); /* STP x21, x22, [sp, #-16]! */
  tag_op(g, 0xA9BF63F7U); /* STP x23, x24, [sp, #-16]! */
  tag_op(g, 0xA9BF6BF9U); /* STP x25, x26, [sp, #-16]! */
  tag_op(g, 0xA9BF73FBU); /* STP x27, x28, [sp, #-16]! */
  tag_op(g, a64_mov_reg(19, 0));
  tag_op(g, a64_mov_reg(20, 1));
  tag_op(g, a64_mov_reg(21, 2));
  tag_op(g, a64_mov_reg(25, 3));
  tag_op(g, a64_movz(22, 0, 0));
  tag_op(g, a64_movz(23, PUDU_VAL_INT, 0));
  tag_op(g, a64_movz(24, PUDU_VAL_FLOAT, 0));
  tag_op(g, a64_ldr_x_item_hdr(26, 25, 0));
  tag_load(g, g->plan.wanted[0], 0U);
}

static void tag_leave(tag_gen_t *g) {
  tag_op(g, 0xA8C173FBU); /* LDP x27, x28, [sp], #16 */
  tag_op(g, 0xA8C16BF9U); /* LDP x25, x26, [sp], #16 */
  tag_op(g, 0xA8C163F7U); /* LDP x23, x24, [sp], #16 */
  emit32(&g->e, 0xA8C15BF5U); /* LDP x21, x22, [sp], #16 */
  emit32(&g->e, 0xA8C153F3U); /* LDP x19, x20, [sp], #16 */
  emit32(&g->e, 0xA8C17BFDU); /* LDP x29, x30, [sp], #16 */
  emit32(&g->e, 0xD65F03C0U); /* RET */
}

/* An instruction on two words, and how it faults. */
static void tag_arith(tag_gen_t *g, uint8_t op, uint16_t dst, uint16_t s1, uint16_t s2) {
  uint8_t a = tag_word(g, s1, 16), b = tag_word(g, s2, 17), rd = tag_word_out(g, dst, 28);
  switch (op) {
    case PUDU_OP_ADD:  tag_op(g, a64_adds(rd, a, b)); tag_exit_if(g, IS_VS, PUDU_VM_OVERFLOW_ADD); break;
    case PUDU_OP_SUB:  tag_op(g, a64_subs(rd, a, b)); tag_exit_if(g, IS_VS, PUDU_VM_OVERFLOW_SUB); break;
    case PUDU_OP_UADD: tag_op(g, a64_adds(rd, a, b)); tag_exit_if(g, IS_HS, PUDU_VM_OVERFLOW_ADD); break;
    case PUDU_OP_USUB: tag_op(g, a64_subs(rd, a, b)); tag_exit_if(g, IS_LO, PUDU_VM_OVERFLOW_SUB); break;
    case PUDU_OP_MUL:
    case PUDU_OP_UMUL:
      tag_op(g, a64_mul(28, a, b));
      if (op == PUDU_OP_MUL) {
        tag_op(g, a64_smulh(27, a, b));
        tag_op(g, a64_cmp_asr63(27, 28));
        tag_exit_if(g, IS_NE, PUDU_VM_OVERFLOW_MUL);
      } else {
        tag_op(g, a64_umulh(27, a, b));
        tag_exit_nonzero(g, 27, PUDU_VM_OVERFLOW_MUL);
      }
      if (rd != 28) tag_op(g, a64_mov_reg(rd, 28));
      break;
    case PUDU_OP_DIV: {
      tag_exit_zero(g, b, PUDU_VM_DIV_ZERO);
      tag_op(g, a64_cmn_imm1(b));
      uint32_t over = g->e.len; tag_op(g, 0);
      emit_mov_imm64(&g->e, 27, 0x8000000000000000ULL);
      tag_op(g, a64_cmp(a, 27));
      tag_exit_if(g, IS_EQ, PUDU_VM_OVERFLOW_DIV);
      tag_point(g, over, 0x54000000U | IS_NE, g->e.len);
      tag_op(g, a64_sdiv(rd, a, b));
      break;
    }
    /* The quotient of the least word by -1 is that word again, so the remainder is 0. */
    case PUDU_OP_REM:
      tag_exit_zero(g, b, PUDU_VM_DIV_ZERO);
      tag_op(g, a64_sdiv(27, a, b));
      tag_op(g, a64_msub(rd, 27, b, a));
      break;
    case PUDU_OP_UDIV:
      tag_exit_zero(g, b, PUDU_VM_DIV_ZERO);
      tag_op(g, a64_udiv(rd, a, b));
      break;
    case PUDU_OP_UREM:
      tag_exit_zero(g, b, PUDU_VM_DIV_ZERO);
      tag_op(g, a64_udiv(27, a, b));
      tag_op(g, a64_msub(rd, 27, b, a));
      break;
    case PUDU_OP_BIT_AND: tag_op(g, a64_and(rd, a, b)); break;
    case PUDU_OP_BIT_OR:  tag_op(g, a64_orr(rd, a, b)); break;
    case PUDU_OP_BIT_XOR: tag_op(g, a64_eor(rd, a, b)); break;
    case PUDU_OP_SHL:     tag_op(g, a64_lslv(rd, a, b)); break;
    case PUDU_OP_SHR:     tag_op(g, a64_asrv(rd, a, b)); break;
    default:              tag_op(g, a64_lsrv(rd, a, b)); break;   /* USHR */
  }
  tag_word_done(g, dst, rd);
}

static void tag_floats(tag_gen_t *g, uint8_t op, uint16_t dst, uint16_t s1, uint16_t s2) {
  int one = op == PUDU_OP_FNEG || op == PUDU_OP_FSQRT || op == PUDU_OP_FABS;
  uint8_t a = tag_real(g, s1, 24), b = one ? 0U : tag_real(g, s2, 25), rd = tag_real_out(g, dst, 26);
  switch (op) {
    case PUDU_OP_FADD:  tag_op(g, a64_fadd(rd, a, b)); break;
    case PUDU_OP_FSUB:  tag_op(g, a64_fsub(rd, a, b)); break;
    case PUDU_OP_FMUL:  tag_op(g, a64_fmul(rd, a, b)); break;
    case PUDU_OP_FDIV:  tag_op(g, a64_fdiv(rd, a, b)); break;
    case PUDU_OP_FNEG:  tag_op(g, a64_fneg(rd, a)); break;
    case PUDU_OP_FSQRT: tag_op(g, a64_fsqrt(rd, a)); break;
    default:            tag_op(g, a64_fabs(rd, a)); break;
  }
  tag_real_done(g, dst, rd);
}

static void tag_copy(tag_gen_t *g, uint16_t dst, uint16_t s1) {
  if (tag_in_float(g, dst) || tag_in_float(g, s1)) {
    uint8_t from = tag_real(g, s1, 24), to = tag_real_out(g, dst, from);
    if (to != from) tag_op(g, a64_fmov(to, from));
    tag_real_done(g, dst, to);
  } else if (tag_in_slot(g, dst) && tag_in_slot(g, s1)) {
    tag_slot(g, 0, 16, 17, s1);
    tag_slot(g, 1, 16, 17, dst);
  } else {
    uint8_t from = tag_word(g, s1, tag_word_out(g, dst, 16)), to = tag_word_out(g, dst, from);
    if (to != from) tag_op(g, a64_mov_reg(to, from));
    tag_word_done(g, dst, to);
  }
}

static void tag_range(tag_gen_t *g, uint8_t op, uint16_t dst, uint16_t s1, uint16_t s2) {
  if (op == PUDU_OP_WRAP) {
    const pudu_range_t *range = &pudu_range_table[s2];
    uint8_t from = tag_word(g, s1, 16), rd = tag_word_out(g, dst, 28);
    tag_op(g, a64_extend_low(rd, from, range->bits, range->is_signed));
    tag_word_done(g, dst, rd);
  } else if (op == PUDU_OP_CHECK_RANGE) {
    const pudu_range_t *range = &pudu_range_table[s1];
    uint8_t value = tag_word(g, dst, 16);
    if (range->is_signed) {
      tag_op(g, a64_extend_low(17, value, range->bits, 1U));
      tag_op(g, a64_cmp(17, value));
      tag_exit_if(g, IS_NE, PUDU_VM_RANGE);
    } else {
      tag_op(g, a64_lsr_imm(17, value, range->bits));
      tag_exit_nonzero(g, 17, PUDU_VM_RANGE);
    }
  } else {
    uint8_t count = tag_word(g, s1, 16);
    if (dst == 0U) {
      tag_op(g, a64_cmp_imm(count, 0));
      tag_exit_if(g, IS_LT, PUDU_VM_SHIFT_NEGATIVE);
    }
    tag_op(g, a64_cmp_imm(count, s2));
    tag_exit_if(g, IS_HS, PUDU_VM_SHIFT_WIDE);
  }
}

static void tag_loop_back(tag_gen_t *g, uint32_t bound_mode, uint16_t target) {
  if (bound_mode == PUDU_VM_COUNTED) {
    tag_op(g, a64_add_imm(22, 22, 1));
    tag_op(g, a64_cmp(22, 20));
    tag_exit_if(g, IS_GT, PUDU_VM_STEP_LIMIT);
  } else if (bound_mode == PUDU_VM_WATCHED) {
    tag_op(g, 0xB9400296U); /* LDR w22, [x20] */
    tag_exit_zero(g, 22, PUDU_VM_STEP_LIMIT);
  }
  g->patches[g->patch_count++] = (jit_patch_t){ g->e.len, target, 0, 0 };
  tag_op(g, 0);
}

static void tag_bytes_at(tag_gen_t *g, uint16_t dst, uint16_t s1, uint16_t s2) {
  uint8_t at = tag_word(g, s2, 16);
  tag_op(g, a64_ldr_w_len_x19_t(17, s1));
  tag_op(g, a64_movz(27, 0, 0));
  tag_op(g, a64_movz(28, PUDU_VAL_VARIANT, 0));
  tag_op(g, a64_cmp(at, 17));
  uint32_t outside = g->e.len; tag_op(g, 0);
  tag_op(g, a64_ldr_x_x19_t(17, s1));
  tag_op(g, a64_ldrb_index(27, 17, at));
  tag_op(g, a64_movk(28, 1, 2));
  /* Unsigned, so an index below zero is past the end too. */
  tag_point(g, outside, 0x54000000U | IS_HS, g->e.len);
  tag_slot(g, 1, 28, 27, dst);
}

static void tag_variant(tag_gen_t *g, uint16_t dst, uint16_t tag, uint16_t payload) {
  uint8_t word;
  if (tag_in_float(g, payload)) {
    tag_op(g, a64_fmov_to_word(27, tag_float_reg(g->plan.home[payload])));
    word = 27;
  } else {
    word = tag_word(g, payload, 27);
  }
  emit_mov_imm64(&g->e, 28, (uint64_t)PUDU_VAL_VARIANT | ((uint64_t)tag << 32));
  tag_slot(g, 1, 28, word, dst);
}

/* The code of one instruction; how many words of the region it stands for. */
static uint32_t tag_instruction(tag_gen_t *g, const uint64_t *code, uint32_t pc, uint32_t bound_mode) {
  static const uint8_t compares[6] = { IS_LT, IS_LE, IS_GT, IS_GE, IS_EQ, IS_NE };
  static const uint8_t float_compares[3] = { 0x4 /* MI */, IS_LS, IS_EQ };
  uint64_t insn = code[pc];
  uint8_t op = PUDU_DECODE_OP(insn);
  uint16_t dst = PUDU_DECODE_DST(insn), s1 = PUDU_DECODE_SRC1(insn), s2 = PUDU_DECODE_SRC2(insn);
  if (plan_ops[op].run == RUN_CALL) { tag_step(g, code, pc); return 1U; }
  switch (op) {
    case PUDU_OP_HALT:
      tag_save(g, plan_returned(&g->plan, pc), pc);
      tag_op(g, a64_movz(0, PUDU_VM_OK, 0));
      tag_leave(g);
      break;
    case PUDU_OP_LOAD_IMM:
      emit_mov_imm64(&g->e, 16, code[pc + 1U]);
      tag_slot(g, 1, 23, 16, dst);
      return 2U;
    case PUDU_OP_MOV: tag_copy(g, dst, s1); break;
    case PUDU_OP_ROUND: tag_round(g, dst, s1, s2); break;
    case PUDU_OP_INT_TO_FLOAT: case PUDU_OP_BITS_FLOAT: tag_to_real(g, dst, s1, op == PUDU_OP_BITS_FLOAT); break;
    case PUDU_OP_FLOAT_TO_INT: case PUDU_OP_FLOAT_BITS: tag_to_word(g, dst, s1, op == PUDU_OP_FLOAT_BITS); break;
    case PUDU_OP_NEG: {
      uint8_t a = tag_word(g, s1, 16), rd = tag_word_out(g, dst, 28);
      tag_op(g, a64_subs(rd, 31, a));
      tag_exit_if(g, IS_VS, PUDU_VM_OVERFLOW_NEG);
      tag_word_done(g, dst, rd);
      break;
    }
    case PUDU_OP_BIT_NOT: {
      uint8_t a = tag_word(g, s1, 16), rd = tag_word_out(g, dst, 28);
      tag_op(g, a64_mvn(rd, a));
      tag_word_done(g, dst, rd);
      break;
    }
    case PUDU_OP_NOT: {
      uint8_t a = tag_word(g, s1, 16);
      tag_op(g, a64_cmp(a, 31));
      return tag_answer(g, code, pc, dst, IS_EQ);
    }
    case PUDU_OP_CMP_LT: case PUDU_OP_CMP_LE: case PUDU_OP_CMP_GT:
    case PUDU_OP_CMP_GE: case PUDU_OP_CMP_EQ: case PUDU_OP_CMP_NE:
    case PUDU_OP_UCMP_LT: case PUDU_OP_UCMP_LE: {
      uint8_t a = tag_word(g, s1, 16), b = tag_word(g, s2, 17);
      tag_op(g, a64_cmp(a, b));
      if (op == PUDU_OP_UCMP_LT) return tag_answer(g, code, pc, dst, IS_LO);
      if (op == PUDU_OP_UCMP_LE) return tag_answer(g, code, pc, dst, IS_LS);
      return tag_answer(g, code, pc, dst, compares[op - PUDU_OP_CMP_LT]);
    }
    case PUDU_OP_FCMP_LT: case PUDU_OP_FCMP_LE: case PUDU_OP_FCMP_EQ: {
      uint8_t a = tag_real(g, s1, 24), b = tag_real(g, s2, 25);
      tag_op(g, a64_fcmp(a, b));
      return tag_answer(g, code, pc, dst, float_compares[op - PUDU_OP_FCMP_LT]);
    }
    case PUDU_OP_JZ:
    case PUDU_OP_JNZ: {
      uint8_t a = tag_word(g, s1, 16);
      g->patches[g->patch_count++] = (jit_patch_t){ g->e.len, s2, op == PUDU_OP_JZ ? 1 : 2, a };
      tag_op(g, 0);
      break;
    }
    case PUDU_OP_JMP:
      g->patches[g->patch_count++] = (jit_patch_t){ g->e.len, s2, 0, 0 };
      tag_op(g, 0);
      break;
    case PUDU_OP_LOOP_BACK: tag_loop_back(g, bound_mode, s2); break;
    case PUDU_OP_FADD: case PUDU_OP_FSUB: case PUDU_OP_FMUL: case PUDU_OP_FDIV:
    case PUDU_OP_FNEG: case PUDU_OP_FSQRT: case PUDU_OP_FABS:
      tag_floats(g, op, dst, s1, s2);
      break;
    /* A length and a variant's tag are the same word of a slot. */
    case PUDU_OP_ARRAY_LEN: case PUDU_OP_STR_LEN: case PUDU_OP_GET_TAG: {
      uint8_t rd = tag_word_out(g, dst, 28);
      tag_op(g, a64_ldr_w_len_x19_t(rd, s1));
      tag_word_done(g, dst, rd);
      break;
    }
    case PUDU_OP_GET_PAYLOAD:
      if (tag_in_float(g, dst)) {
        tag_op(g, a64_ldr_d_x19_t(tag_float_reg(g->plan.home[dst]), s1));
      } else {
        uint8_t rd = tag_word_out(g, dst, 28);
        tag_op(g, a64_ldr_x_x19_t(rd, s1));
        tag_word_done(g, dst, rd);
      }
      break;
    case PUDU_OP_GET_FIELD:
    case PUDU_OP_GET_VARIANT_FIELD:
      tag_field(g, s1, s2, op == PUDU_OP_GET_FIELD);
      tag_from_slot(g, dst, s2);
      break;
    case PUDU_OP_ARRAY_GET:
      tag_item(g, s1, s2);
      tag_from_slot(g, dst, 0);
      break;
    case PUDU_OP_SET_FIELD:
      tag_field(g, dst, s1, 1);
      tag_to_slot(g, s1, s2);
      break;
    case PUDU_OP_ARRAY_SET:
      tag_item(g, dst, s1);
      tag_to_slot(g, 0, s2);
      break;
    case PUDU_OP_VIEW_ITEM: case PUDU_OP_KEEP_ITEM: case PUDU_OP_OWN_ITEM:
      tag_item(g, s1, s2);
      tag_inner(g, (uint32_t)op - PUDU_OP_VIEW_ITEM, dst, 0);
      break;
    case PUDU_OP_VIEW_FIELD: case PUDU_OP_KEEP_FIELD: case PUDU_OP_OWN_FIELD:
      tag_field(g, s1, s2, 1);
      tag_inner(g, (uint32_t)op - PUDU_OP_VIEW_FIELD, dst, s2);
      break;
    case PUDU_OP_PUT_ITEM:
    case PUDU_OP_PUT_FIELD: {
      uint16_t at = op == PUDU_OP_PUT_FIELD ? s1 : 0U;
      if (op == PUDU_OP_PUT_FIELD) tag_field(g, dst, s1, 1); else tag_item(g, dst, s1);
      tag_slot(g, 0, 28, 27, s2);
      tag_op(g, a64_mark_sole(28, 28));
      tag_op(g, a64_str_x_item_hdr(28, 17, at));
      tag_op(g, a64_str_x_field(27, 17, at));
      break;
    }
    case PUDU_OP_ARRAY_PUSH: tag_push(g, dst, s1); break;
    case PUDU_OP_ARRAY_OWN: tag_exit_zero(g, tag_word(g, s1, 16), EXIT_STEP); break;
    case PUDU_OP_STR_EQ: tag_text_eq(g, dst, s1, s2); break;
    case PUDU_OP_MAKE_VARIANT: tag_variant(g, dst, s1, s2); break;
    case PUDU_OP_BYTES_AT: tag_bytes_at(g, dst, s1, s2); break;
    case PUDU_OP_VARIANT_EQ: {
      tag_op(g, a64_ldr_w_len_x19_t(16, s1));
      tag_op(g, a64_ldr_w_len_x19_t(17, s2));
      tag_op(g, a64_cmp(16, 17));
      uint32_t over = g->e.len; tag_op(g, 0);
      tag_op(g, a64_ldr_x_x19_t(16, s1));
      tag_op(g, a64_ldr_x_x19_t(17, s2));
      tag_op(g, a64_cmp(16, 17));
      tag_point(g, over, 0x54000000U | IS_NE, g->e.len);
      return tag_answer(g, code, pc, dst, IS_EQ);
    }
    case PUDU_OP_CHECK_RANGE: case PUDU_OP_WRAP: case PUDU_OP_SHIFT_CHECK:
      tag_range(g, op, dst, s1, s2);
      break;
    case PUDU_OP_ARENA_MARK: {
      uint8_t rd = tag_word_out(g, dst, 28);
      tag_op(g, a64_ldr_x_field(rd, 25, 0));   /* arena->used */
      tag_word_done(g, dst, rd);
      break;
    }
    /* Nothing was taken since the mark, or the interpreter gives it back. */
    case PUDU_OP_ARENA_RESET: {
      uint8_t mark = tag_word(g, s1, 16);
      tag_op(g, a64_ldr_x_field(17, 25, 0));
      tag_op(g, a64_cmp(mark, 17));
      tag_exit_if(g, IS_LO, EXIT_STEP);
      break;
    }
    default: tag_arith(g, op, dst, s1, s2); break;
  }
  return 1U;
}

/* The code branched to out of the region's own: a step for each instruction
   that asks for one, and one way out for each fault. */
static void tag_exits(tag_gen_t *g, const uint64_t *code) {
  uint32_t returned[TAG_MAX_EXITS / 2U], returned_count = 0;
  for (uint32_t i = 0; i < g->exit_count && !g->e.oom; i++) {
    const tag_exit_t *out = &g->exits[i];
    if (out->code == EXIT_STEP) {
      /* Every way to one instruction's step stands in a row here. */
      if (i == 0U || g->exits[i - 1U].code != EXIT_STEP || g->exits[i - 1U].pc != out->pc) {
        uint32_t step = g->e.len, last = i;
        while (last < g->exit_count && g->exits[last].code == EXIT_STEP && g->exits[last].pc == out->pc) {
          tag_point(g, g->exits[last].at, g->exits[last].word, step);
          last++;
        }
        g->pc = out->pc;
        tag_step(g, code, out->pc);
        tag_op(g, a64_b((int32_t)g->resumes[out->pc] - (int32_t)g->e.len));
      }
      continue;
    }
    tag_point(g, out->at, out->word, g->e.len);
    tag_op(g, a64_movz(16, out->pc, 0));
    if (out->code != EXIT_RETURNED) tag_op(g, a64_movz(0, (uint16_t)out->code, 0));
    if (returned_count >= sizeof returned / sizeof returned[0]) { g->e.oom = 1; return; }
    returned[returned_count++] = g->e.len;
    tag_op(g, 0);
  }
  for (uint32_t i = 0; i < returned_count; i++) tag_point(g, returned[i], 0x14000000U, g->e.len);
  tag_op(g, 0xB90002B0U); /* STR w16, [x21] */
  tag_leave(g);
}

static void tag_region(tag_gen_t *g, const uint64_t *code, uint32_t bound_mode) {
  tag_enter(g);
  for (uint32_t pc = 0; pc < g->plan.len && !g->e.oom;) {
    if (g->plan.is_back_target[pc]) while ((g->e.len & 3U) != 0U) tag_op(g, a64_nop());
    g->pc = pc;
    g->starts[pc] = g->e.len;
    uint32_t width = tag_instruction(g, code, pc, bound_mode);
    g->resumes[pc] = g->e.len;
    pc += width;
  }
  tag_exits(g, code);
  if (g->e.oom) return;
  for (uint32_t i = 0; i < g->patch_count; i++) {
    static const uint32_t branches[5] = { 0x14000000U, 0xB4000000U, 0xB5000000U, 0x94000000U, 0x54000000U };
    const jit_patch_t *patch = &g->patches[i];
    tag_point(g, patch->insn_idx, branches[patch->kind] | patch->reg, g->starts[patch->target_bc]);
  }
}

/* Generates a region the cache does not hold, then runs it. `at` is its slot;
   -1 when the generator does not take the region. */
static int32_t jit_generate_tagged(const jit_place_t *at, const uint64_t *code, void *slots, int64_t bound,
                                   int32_t *fault_pc, void *arena) {
  tag_gen_t *g = (tag_gen_t *)calloc(1U, sizeof *g);
  if (!g) return -1;
  if (!plan_region(&g->plan, code)) { free(g); return -1; }
  g->e.buf = at->buf;
  jit_begin_write();
  tag_region(g, code, at->mode & ~JIT_TAGGED_MODE);
  uint32_t len = g->e.len;
  int failed = g->e.oom;
  free(g);
  if (failed) return jit_abandon(at->meta, at->buf);
  jit_end_write(at->buf, (size_t)len * 4U);
  at->meta->hash = at->hash;
  at->meta->bc_len = at->bc_len;
  at->meta->mode = at->mode;
  memcpy(at->meta->bc_copy, code, (size_t)at->bc_len * sizeof(uint64_t));
  return ((pudu_jit_tagged_fn)(void *)at->buf)(slots, bound, fault_pc, arena);
}

#endif /* PUDU_VM_JIT_TAGGED_H */
