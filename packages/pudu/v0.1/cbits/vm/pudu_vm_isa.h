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
 *   bits 56..63 : what a value read out of an aggregate is, for compiled code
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
  PUDU_VM_HTTP_MALFORMED = 12,
  PUDU_VM_RANGE          = 13,
  PUDU_VM_SHIFT_NEGATIVE = 14,
  PUDU_VM_SHIFT_WIDE     = 15
} pudu_vm_fault_t;

typedef enum {
  /* Core integer & control (0..19) */
  /* Ends a run. In a region of tagged values its operands say what is read
     back: the registers before `dst`, or all when it is 0, and `src1`. */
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

  /* Fixed-width integers (51..61): widths below 64 bits run on the 64-bit
     operations followed by CHECK_RANGE or WRAP; 64-bit unsigned has its own. */
  PUDU_OP_CHECK_RANGE  = 51,
  PUDU_OP_WRAP         = 52,
  PUDU_OP_SHIFT_CHECK  = 53,
  PUDU_OP_UADD         = 54,
  PUDU_OP_USUB         = 55,
  PUDU_OP_UMUL         = 56,
  PUDU_OP_UDIV         = 57,
  PUDU_OP_UREM         = 58,
  PUDU_OP_UCMP_LT      = 59,
  PUDU_OP_UCMP_LE      = 60,
  PUDU_OP_USHR         = 61,

  /* Integer-keyed maps (62..66). */
  PUDU_OP_MAP_GET      = 62,
  PUDU_OP_MAP_INSERT   = 63,
  PUDU_OP_MAP_CONTAINS = 64,
  PUDU_OP_MAP_REMOVE   = 65,
  PUDU_OP_MAP_SIZE     = 66,

  /* Drops the last item of an owned array; an empty array stays empty. */
  PUDU_OP_ARRAY_POP    = 67,

  /* Joins two strings; the left one grows in place when it ends at the
     arena's top, and is copied otherwise. */
  PUDU_OP_STR_CONCAT   = 68,

  /* Gives an array register storage of its own: its items are copied into
     the arena, so a later write in place reaches no other register. */
  PUDU_OP_ARRAY_COPY   = 69,

  /* The byte at an index as an Option, tag 0 past either end. */
  PUDU_OP_BYTES_AT     = 70,

  /* Whether two variants have one tag and one payload word. */
  PUDU_OP_VARIANT_EQ   = 71,

  /* A scalar's word as text; the last operand is a pudu_text_form_t. */
  PUDU_OP_STR_OF       = 72,

  /* The characters in a string, where STR_LEN is its bytes. */
  PUDU_OP_STR_SCALARS  = 73,

  /* Keeps the arena's top in a register, and brings the top back to it. */
  PUDU_OP_ARENA_MARK   = 74,
  PUDU_OP_ARENA_RESET  = 75,

  /* A part of a variant whose parts stand in storage of their own: the slot's
     length word is its tag, so no length is there to check. */
  PUDU_OP_GET_VARIANT_FIELD = 76,

  /* A whole number read from text, as an Option. */
  PUDU_OP_STR_TO_INT   = 77,

  /* Storage inside an array or record that only its own slot points at is
     marked `PUDU_VAL_SOLE` there. VIEW reads such a slot for a read that ends
     at once, KEEP reads one to keep and clears the mark, OWN gives the slot
     storage of its own unless it is marked, and PUT stores into the slot an
     owned register is no longer needed for. */
  PUDU_OP_VIEW_ITEM    = 78,
  PUDU_OP_VIEW_FIELD   = 79,
  PUDU_OP_KEEP_ITEM    = 80,
  PUDU_OP_KEEP_FIELD   = 81,
  PUDU_OP_OWN_ITEM     = 82,
  PUDU_OP_OWN_FIELD    = 83,
  PUDU_OP_PUT_ITEM     = 84,
  PUDU_OP_PUT_FIELD    = 85,

  /* A string with a scalar's word written after it as text: STR_CONCAT of
     what STR_OF makes, one instruction for each form, in the forms' order. */
  PUDU_OP_STR_PUT_SIGNED    = 86,
  PUDU_OP_STR_PUT_UNSIGNED  = 87,
  PUDU_OP_STR_PUT_BOOL      = 88,
  PUDU_OP_STR_PUT_CHARACTER = 89,

  /* ARRAY_COPY unless the guard register says it was done and nothing has
     shared the storage since; sets the guard. */
  PUDU_OP_ARRAY_OWN    = 90,

  /* Functions of Float64 values (91..96). ROUND's last operand is a
     pudu_round_t; MATH reads both operands and names a pudu_math_t. */
  PUDU_OP_ROUND        = 91,
  PUDU_OP_INT_TO_FLOAT = 92,
  PUDU_OP_FLOAT_TO_INT = 93,
  PUDU_OP_FLOAT_BITS   = 94,
  PUDU_OP_BITS_FLOAT   = 95,
  PUDU_OP_MATH         = 96,

  PUDU_OP_COUNT        = 97
} pudu_vm_opcode_t;

typedef enum {
  PUDU_ROUND_DOWN = 0, PUDU_ROUND_UP = 1, PUDU_ROUND_ZERO = 2, PUDU_ROUND_AWAY = 3, PUDU_ROUND_EVEN = 4,
  PUDU_ROUND_COUNT = 5
} pudu_round_t;

typedef enum {
  PUDU_MATH_CBRT = 0, PUDU_MATH_SIN = 1, PUDU_MATH_COS = 2, PUDU_MATH_TAN = 3, PUDU_MATH_ASIN = 4,
  PUDU_MATH_ACOS = 5, PUDU_MATH_ATAN = 6, PUDU_MATH_EXP = 7, PUDU_MATH_LN = 8, PUDU_MATH_LOG2 = 9,
  PUDU_MATH_LOG10 = 10, PUDU_MATH_SINH = 11, PUDU_MATH_COSH = 12, PUDU_MATH_TANH = 13, PUDU_MATH_ATAN2 = 14,
  PUDU_MATH_POW = 15, PUDU_MATH_HYPOT = 16, PUDU_MATH_COUNT = 17
} pudu_math_t;

/* What the word STR_OF writes stands for. */
typedef enum { PUDU_TEXT_SIGNED = 0, PUDU_TEXT_UNSIGNED = 1, PUDU_TEXT_BOOL = 2, PUDU_TEXT_CHARACTER = 3 } pudu_text_form_t;

/* Range codes of CHECK_RANGE and WRAP, indexing pudu_range_table. */
typedef enum {
  PUDU_RANGE_I8  = 0,
  PUDU_RANGE_I16 = 1,
  PUDU_RANGE_I32 = 2,
  PUDU_RANGE_U8  = 3,
  PUDU_RANGE_U16 = 4,
  PUDU_RANGE_U32 = 5,
  PUDU_RANGE_COUNT = 6
} pudu_range_code_t;

typedef struct {
  int64_t  lo;
  int64_t  hi;
  uint32_t bits;
  uint32_t is_signed;
} pudu_range_t;

static const pudu_range_t pudu_range_table[PUDU_RANGE_COUNT] = {
  { INT8_MIN,  INT8_MAX,   8, 1 },
  { INT16_MIN, INT16_MAX, 16, 1 },
  { INT32_MIN, INT32_MAX, 32, 1 },
  { 0,         UINT8_MAX,  8, 0 },
  { 0,         UINT16_MAX, 16, 0 },
  { 0,         UINT32_MAX, 32, 0 }
};

/* The value a range's width reads `x` as: sign-extended or masked. */
static inline int64_t pudu_range_wrap(uint32_t code, int64_t x) {
  const pudu_range_t *r = &pudu_range_table[code];
  uint64_t mask = (1ULL << r->bits) - 1ULL;
  uint64_t low = (uint64_t)x & mask;
  if (r->is_signed && (low >> (r->bits - 1U)) != 0ULL) return (int64_t)(low | ~mask);
  return (int64_t)low;
}

#define PUDU_DECODE_OP(w)   ((uint8_t)((w) & 0xFFU))
#define PUDU_DECODE_DST(w)  ((uint16_t)(((w) >> 8) & 0xFFFFU))
#define PUDU_DECODE_SRC1(w) ((uint16_t)(((w) >> 24) & 0xFFFFU))
#define PUDU_DECODE_SRC2(w) ((uint16_t)(((w) >> 40) & 0xFFFFU))
#define PUDU_DECODE_NAMED(w) ((uint8_t)((w) >> 56))

/* What the planner knows of the value an instruction reads out of an
   aggregate; 0 when it is not one word. MATH keeps its function there. */
enum { PUDU_NAMED_SCALAR = 1, PUDU_NAMED_FLOAT = 2 };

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

static inline int pudu_uadd64_checked(uint64_t a, uint64_t b, uint64_t *out) {
  *out = a + b;
  return *out < a;
}

static inline int pudu_usub64_checked(uint64_t a, uint64_t b, uint64_t *out) {
  *out = a - b;
  return b > a;
}

static inline int pudu_umul64_checked(uint64_t a, uint64_t b, uint64_t *out) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_mul_overflow(a, b, out);
#else
  *out = a * b;
  return a != 0U && *out / a != b;
#endif
}

/* How a run is bounded. A run given a `limit` counts its back edges and calls;
 * a run given `running` goes on while that word is not 0. Either bound ends the
 * run with PUDU_VM_STEP_LIMIT. Compiled code follows one of them, the count when
 * both are given. */
enum {
  PUDU_VM_UNBOUNDED = 0,
  PUDU_VM_COUNTED   = 1,
  PUDU_VM_WATCHED   = 4
};

static inline uint32_t pudu_vm_bound_mode(int64_t limit, const int32_t *running) {
  if (limit >= 0) return PUDU_VM_COUNTED;
  return running ? PUDU_VM_WATCHED : PUDU_VM_UNBOUNDED;
}

/* The one word compiled code takes for its bound: the count, or where to look. */
static inline int64_t pudu_vm_bound_word(int64_t limit, const int32_t *running) {
  return (limit < 0 && running) ? (int64_t)(intptr_t)running : limit;
}

static inline int pudu_vm_spent(int64_t *steps, int64_t limit, const int32_t *running) {
  if (limit >= 0 && ++*steps > limit) return 1;
  return running != NULL && __atomic_load_n(running, __ATOMIC_RELAXED) == 0;
}

#endif /* PUDU_VM_ISA_H */
