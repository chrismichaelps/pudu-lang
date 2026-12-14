/*
 * Layer 0: pudu_vm_isa.h — 64-bit bit-packed register ISA, fault codes,
 * and checked 64-bit signed integer arithmetic.
 *
 * Dependencies: standard C11 headers only (Layer 0, zero internal deps).
 *
 * Instruction layout (64-bit word):
 *   bits  0.. 7 : opcode (uint8_t)
 *   bits  8..23 : dst    (uint16_t register index)
 *   bits 24..39 : src1   (uint16_t register index)
 *   bits 40..55 : src2   (uint16_t register index or jump target PC)
 */

#ifndef PUDU_VM_ISA_H
#define PUDU_VM_ISA_H

#include <limits.h>
#include <stddef.h>
#include <stdint.h>

typedef enum {
  PUDU_VM_OK             = 0,
  PUDU_VM_DIV_ZERO       = 1,
  PUDU_VM_OVERFLOW_ADD   = 2,
  PUDU_VM_OVERFLOW_SUB   = 3,
  PUDU_VM_OVERFLOW_MUL   = 4,
  PUDU_VM_OVERFLOW_DIV   = 5,
  PUDU_VM_OVERFLOW_NEG   = 6,
  PUDU_VM_STEP_LIMIT     = 7,
  PUDU_VM_STACK_OVERFLOW = 8,
  PUDU_VM_INDEX_OOB      = 9,
  PUDU_VM_OOM            = 10,
  PUDU_VM_BAD_OP         = 11,
  PUDU_VM_HTTP_MALFORMED = 12
} pudu_vm_fault_t;

typedef enum {
  /* Core integer & control (0..19) */
  PUDU_OP_HALT        = 0,
  PUDU_OP_LOAD_IMM    = 1,
  PUDU_OP_MOV         = 2,
  PUDU_OP_ADD         = 3,
  PUDU_OP_SUB         = 4,
  PUDU_OP_MUL         = 5,
  PUDU_OP_DIV         = 6,
  PUDU_OP_REM         = 7,
  PUDU_OP_NEG         = 8,
  PUDU_OP_CMP_LT      = 9,
  PUDU_OP_CMP_LE      = 10,
  PUDU_OP_CMP_GT      = 11,
  PUDU_OP_CMP_GE      = 12,
  PUDU_OP_CMP_EQ      = 13,
  PUDU_OP_CMP_NE      = 14,
  PUDU_OP_NOT         = 15,
  PUDU_OP_JZ          = 16,
  PUDU_OP_JNZ         = 17,
  PUDU_OP_JMP         = 18,
  PUDU_OP_LOOP_BACK   = 19,

  /* Bitwise & shift (20..25) */
  PUDU_OP_BIT_AND     = 20,
  PUDU_OP_BIT_OR      = 21,
  PUDU_OP_BIT_XOR     = 22,
  PUDU_OP_BIT_NOT     = 23,
  PUDU_OP_SHL         = 24,
  PUDU_OP_SHR         = 25,

  /* IEEE-754 Float64 (26..33) */
  PUDU_OP_FADD        = 26,
  PUDU_OP_FSUB        = 27,
  PUDU_OP_FMUL        = 28,
  PUDU_OP_FDIV        = 29,
  PUDU_OP_FNEG        = 30,
  PUDU_OP_FCMP_LT     = 31,
  PUDU_OP_FCMP_LE     = 32,
  PUDU_OP_FCMP_EQ     = 33,

  /* Call frames (34..36) */
  PUDU_OP_CALL        = 34,
  PUDU_OP_TAILCALL    = 35,
  PUDU_OP_RET         = 36,

  /* Aggregate & string ops (37..44) */
  PUDU_OP_MAKE_RECORD = 37,
  PUDU_OP_GET_FIELD   = 38,
  PUDU_OP_SET_FIELD   = 39,
  PUDU_OP_ARRAY_GET   = 40,
  PUDU_OP_ARRAY_LEN   = 41,
  PUDU_OP_STR_LEN     = 42,
  PUDU_OP_STR_EQ      = 43,
  PUDU_OP_ARRAY_SET    = 44,
  PUDU_OP_FSQRT        = 45,
  PUDU_OP_FABS         = 46,
  PUDU_OP_ARRAY_PUSH   = 47,
  PUDU_OP_MAKE_VARIANT = 48,
  PUDU_OP_GET_TAG      = 49,
  PUDU_OP_GET_PAYLOAD  = 50,

  PUDU_OP_COUNT        = 51
} pudu_vm_opcode_t;

#define PUDU_DECODE_OP(w)   ((uint8_t)((w) & 0xFFU))
#define PUDU_DECODE_DST(w)  ((uint16_t)(((w) >> 8) & 0xFFFFU))
#define PUDU_DECODE_SRC1(w) ((uint16_t)(((w) >> 24) & 0xFFFFU))
#define PUDU_DECODE_SRC2(w) ((uint16_t)(((w) >> 40) & 0xFFFFU))

#if defined(__GNUC__) || defined(__clang__)
#define PUDU_LIKELY(x)   __builtin_expect(!!(x), 1)
#define PUDU_UNLIKELY(x) __builtin_expect(!!(x), 0)
#else
#define PUDU_LIKELY(x)   (x)
#define PUDU_UNLIKELY(x) (x)
#endif

static inline int pudu_add64_checked(int64_t a, int64_t b, int64_t *out) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_add_overflow(a, b, out);
#else
  uint64_t ua = (uint64_t)a, ub = (uint64_t)b, ur = ua + ub;
  *out = (int64_t)ur;
  return (int)((~(ua ^ ub) & (ua ^ ur)) >> 63);
#endif
}

static inline int pudu_sub64_checked(int64_t a, int64_t b, int64_t *out) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_sub_overflow(a, b, out);
#else
  uint64_t ua = (uint64_t)a, ub = (uint64_t)b, ur = ua - ub;
  *out = (int64_t)ur;
  return (int)(((ua ^ ub) & (ua ^ ur)) >> 63);
#endif
}

static inline int pudu_mul64_checked(int64_t a, int64_t b, int64_t *out) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_mul_overflow(a, b, out);
#else
  if (a == 0 || b == 0) { *out = 0; return 0; }
  if ((a == INT64_MIN && b == -1) || (b == INT64_MIN && a == -1)) return 1;
  int64_t p = (int64_t)((uint64_t)a * (uint64_t)b);
  if (p / b != a) return 1;
  *out = p;
  return 0;
#endif
}

#endif /* PUDU_VM_ISA_H */
