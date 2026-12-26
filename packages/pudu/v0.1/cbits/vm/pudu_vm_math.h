/*
 * Layer 1: pudu_vm_math.h — functions of Float64 values as instructions.
 *
 * ROUND and the conversions are one machine instruction on every target that
 * has a generator; MATH names a function of the platform's math library, the
 * one the evaluator calls, so both answer the same bits.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h, pudu_vm_value.h).
 */

#ifndef PUDU_VM_MATH_H
#define PUDU_VM_MATH_H

#include "pudu_vm_isa.h"
#include "pudu_vm_value.h"
#include <math.h>
#include <string.h>

typedef double (*pudu_math_one_t)(double);
typedef double (*pudu_math_two_t)(double, double);

/* Indexed by pudu_round_t. */
static const pudu_math_one_t pudu_round_table[PUDU_ROUND_COUNT] = {
  [PUDU_ROUND_DOWN] = floor, [PUDU_ROUND_UP] = ceil, [PUDU_ROUND_ZERO] = trunc,
  [PUDU_ROUND_AWAY] = round, [PUDU_ROUND_EVEN] = nearbyint
};

/* Indexed by pudu_math_t: a function of one value stands in the first column. */
static const struct { pudu_math_one_t one; pudu_math_two_t two; } pudu_math_table[PUDU_MATH_COUNT] = {
  [PUDU_MATH_CBRT] = { cbrt, NULL },   [PUDU_MATH_SIN] = { sin, NULL },     [PUDU_MATH_COS] = { cos, NULL },
  [PUDU_MATH_TAN] = { tan, NULL },     [PUDU_MATH_ASIN] = { asin, NULL },   [PUDU_MATH_ACOS] = { acos, NULL },
  [PUDU_MATH_ATAN] = { atan, NULL },   [PUDU_MATH_EXP] = { exp, NULL },     [PUDU_MATH_LN] = { log, NULL },
  [PUDU_MATH_LOG2] = { log2, NULL },   [PUDU_MATH_LOG10] = { log10, NULL }, [PUDU_MATH_SINH] = { sinh, NULL },
  [PUDU_MATH_COSH] = { cosh, NULL },   [PUDU_MATH_TANH] = { tanh, NULL },   [PUDU_MATH_ATAN2] = { NULL, atan2 },
  [PUDU_MATH_POW] = { NULL, pow },     [PUDU_MATH_HYPOT] = { NULL, hypot }
};

/* The whole part, held to the range of a word; not a number answers 0. */
static inline int64_t pudu_float_whole(double x) {
  if (x != x) return 0;
  if (x >= 9223372036854775808.0) return INT64_MAX;
  if (x < -9223372036854775808.0) return INT64_MIN;
  return (int64_t)x;
}

static inline pudu_vm_fault_t pudu_vm_math(uint64_t insn, pudu_val_t *fr) {
  uint16_t dst = PUDU_DECODE_DST(insn), s1 = PUDU_DECODE_SRC1(insn), s2 = PUDU_DECODE_SRC2(insn);
  uint8_t which = PUDU_DECODE_NAMED(insn);
  switch (PUDU_DECODE_OP(insn)) {
    case PUDU_OP_ROUND:
      if (s2 >= PUDU_ROUND_COUNT) return PUDU_VM_BAD_OP;
      fr[dst] = pudu_val_float(pudu_round_table[s2](fr[s1].as.f));
      return PUDU_VM_OK;
    case PUDU_OP_INT_TO_FLOAT: fr[dst] = pudu_val_float((double)fr[s1].as.i); return PUDU_VM_OK;
    case PUDU_OP_FLOAT_TO_INT: fr[dst] = pudu_val_int(pudu_float_whole(fr[s1].as.f)); return PUDU_VM_OK;
    case PUDU_OP_FLOAT_BITS: {
      int64_t bits;
      memcpy(&bits, &fr[s1].as.f, sizeof bits);
      fr[dst] = pudu_val_int(bits);
      return PUDU_VM_OK;
    }
    case PUDU_OP_BITS_FLOAT: {
      double x;
      memcpy(&x, &fr[s1].as.i, sizeof x);
      fr[dst] = pudu_val_float(x);
      return PUDU_VM_OK;
    }
    default:
      if (which >= PUDU_MATH_COUNT) return PUDU_VM_BAD_OP;
      fr[dst] = pudu_val_float(pudu_math_table[which].one != NULL
        ? pudu_math_table[which].one(fr[s1].as.f)
        : pudu_math_table[which].two(fr[s1].as.f, fr[s2].as.f));
      return PUDU_VM_OK;
  }
}

#endif /* PUDU_VM_MATH_H */
