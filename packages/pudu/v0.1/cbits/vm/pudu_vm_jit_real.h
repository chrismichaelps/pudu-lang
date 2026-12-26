/*
 * Layer 2: pudu_vm_jit_real.h — machine code that rounds a Float64 and
 * converts between a float and a word.
 *
 * Dependencies: Layer 2 (pudu_vm_jit_slots.h).
 */

#ifndef PUDU_VM_JIT_REAL_H
#define PUDU_VM_JIT_REAL_H

#include "pudu_vm_jit_slots.h"

/* FRINTM, FRINTP, FRINTZ, FRINTA and FRINTN, in the order of pudu_round_t. */
static void tag_round(tag_gen_t *g, uint16_t dst, uint16_t s1, uint16_t way) {
  static const uint32_t rounds[PUDU_ROUND_COUNT] = { 0x1E654000U, 0x1E64C000U, 0x1E65C000U, 0x1E664000U, 0x1E644000U };
  uint8_t a = tag_real(g, s1, 24), rd = tag_real_out(g, dst, 26);
  tag_op(g, rounds[way] | ((uint32_t)a << 5) | rd);
  tag_real_done(g, dst, rd);
}

static void tag_to_real(tag_gen_t *g, uint16_t dst, uint16_t s1, int bits) {
  uint8_t a = tag_word(g, s1, 16), rd = tag_real_out(g, dst, 26);
  tag_op(g, bits ? a64_fmov_to_real(rd, a) : a64_scvtf(rd, a));
  tag_real_done(g, dst, rd);
}

static void tag_to_word(tag_gen_t *g, uint16_t dst, uint16_t s1, int bits) {
  uint8_t a = tag_real(g, s1, 24), rd = tag_word_out(g, dst, 28);
  tag_op(g, bits ? a64_fmov_to_word(rd, a) : a64_fcvtzs(rd, a));
  tag_word_done(g, dst, rd);
}

#endif /* PUDU_VM_JIT_REAL_H */
