/*
 * Layer 1: pudu_vm_plan.h — What each tagged instruction reads and writes, and
 * where a region's registers live when it runs as machine code.
 *
 * A region's hottest scalars stand in hardware registers; every other register
 * stays in its slot. Two scalars share a hardware register when no instruction
 * lies in the span of both. A call into the interpreter loses the hardware registers,
 * so the plan says at each instruction which of them hold a word their slot
 * does not have yet, and which are read again before they are written.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#ifndef PUDU_VM_PLAN_H
#define PUDU_VM_PLAN_H

#include "pudu_vm_isa.h"
#include <string.h>

#define PLAN_MAX_CODE  1024U
#define PLAN_MAX_REGS  1024U
#define PLAN_MAX_FIELDS 2047U  /* the farthest slot, its count included, a load can name */
#define PLAN_WORDS     16U   /* hardware registers for words: numbers 0..15 */
#define PLAN_HARDWARE  32U   /* those and the ones for floats: numbers 16..31 */
#define PLAN_IN_SLOT   0xFFU
#define PLAN_NOWHERE   0xFFFFU

/* How an instruction uses an operand. A SCALAR or FLOAT is a payload word
   alone; a WHOLE value needs its slot's kind and length too. ANY and COPY say
   nothing of the kind: a COPY has the kind of what it copies. NAMED is a write
   whose kind the planner put in the instruction. */
typedef enum {
  USE_NONE = 0,
  READ_SCALAR, READ_FLOAT, READ_WHOLE, READ_ANY,
  WRITE_SCALAR, WRITE_FLOAT, WRITE_WHOLE, WRITE_COPY, WRITE_NAMED,
  CHANGE_SCALAR, CHANGE_WHOLE
} plan_use_t;

/* How an instruction runs: not at all here, as machine code, as a call into
   the interpreter, or as machine code that makes that call when it must. */
typedef enum { RUN_NOT = 0, RUN_CODE, RUN_CALL, RUN_EITHER } plan_run_t;

typedef struct { uint8_t run, dst, s1, s2; } plan_op_t;

#define PLAN_BINARY(kind_in, kind_out) { RUN_CODE, kind_out, kind_in, kind_in }
#define PLAN_WORDS2 PLAN_BINARY(READ_SCALAR, WRITE_SCALAR)
#define PLAN_FLOATS PLAN_BINARY(READ_FLOAT, WRITE_FLOAT)

static const plan_op_t plan_ops[PUDU_OP_COUNT] = {
  [PUDU_OP_HALT]        = { RUN_CODE, USE_NONE, USE_NONE, USE_NONE },
  [PUDU_OP_LOAD_IMM]    = { RUN_CODE, WRITE_WHOLE, USE_NONE, USE_NONE },
  [PUDU_OP_MOV]         = { RUN_CODE, WRITE_COPY, READ_ANY, USE_NONE },
  [PUDU_OP_ADD]         = PLAN_WORDS2,
  [PUDU_OP_SUB]         = PLAN_WORDS2,
  [PUDU_OP_MUL]         = PLAN_WORDS2,
  [PUDU_OP_DIV]         = PLAN_WORDS2,
  [PUDU_OP_REM]         = PLAN_WORDS2,
  [PUDU_OP_NEG]         = { RUN_CODE, WRITE_SCALAR, READ_SCALAR, USE_NONE },
  [PUDU_OP_CMP_LT]      = PLAN_WORDS2,
  [PUDU_OP_CMP_LE]      = PLAN_WORDS2,
  [PUDU_OP_CMP_GT]      = PLAN_WORDS2,
  [PUDU_OP_CMP_GE]      = PLAN_WORDS2,
  [PUDU_OP_CMP_EQ]      = PLAN_WORDS2,
  [PUDU_OP_CMP_NE]      = PLAN_WORDS2,
  [PUDU_OP_NOT]         = { RUN_CODE, WRITE_SCALAR, READ_SCALAR, USE_NONE },
  [PUDU_OP_JZ]          = { RUN_CODE, USE_NONE, READ_SCALAR, USE_NONE },
  [PUDU_OP_JNZ]         = { RUN_CODE, USE_NONE, READ_SCALAR, USE_NONE },
  [PUDU_OP_JMP]         = { RUN_CODE, USE_NONE, USE_NONE, USE_NONE },
  [PUDU_OP_LOOP_BACK]   = { RUN_CODE, USE_NONE, USE_NONE, USE_NONE },
  [PUDU_OP_BIT_AND]     = PLAN_WORDS2,
  [PUDU_OP_BIT_OR]      = PLAN_WORDS2,
  [PUDU_OP_BIT_XOR]     = PLAN_WORDS2,
  [PUDU_OP_BIT_NOT]     = { RUN_CODE, WRITE_SCALAR, READ_SCALAR, USE_NONE },
  [PUDU_OP_SHL]         = PLAN_WORDS2,
  [PUDU_OP_SHR]         = PLAN_WORDS2,
  [PUDU_OP_FADD]        = PLAN_FLOATS,
  [PUDU_OP_FSUB]        = PLAN_FLOATS,
  [PUDU_OP_FMUL]        = PLAN_FLOATS,
  [PUDU_OP_FDIV]        = PLAN_FLOATS,
  [PUDU_OP_FNEG]        = { RUN_CODE, WRITE_FLOAT, READ_FLOAT, USE_NONE },
  [PUDU_OP_FCMP_LT]     = PLAN_BINARY(READ_FLOAT, WRITE_SCALAR),
  [PUDU_OP_FCMP_LE]     = PLAN_BINARY(READ_FLOAT, WRITE_SCALAR),
  [PUDU_OP_FCMP_EQ]     = PLAN_BINARY(READ_FLOAT, WRITE_SCALAR),
  [PUDU_OP_MAKE_RECORD] = { RUN_CALL, WRITE_WHOLE, READ_ANY, USE_NONE },
  [PUDU_OP_GET_FIELD]   = { RUN_CODE, WRITE_NAMED, READ_WHOLE, USE_NONE },
  [PUDU_OP_SET_FIELD]   = { RUN_CODE, CHANGE_WHOLE, USE_NONE, READ_ANY },
  [PUDU_OP_ARRAY_GET]   = { RUN_CODE, WRITE_NAMED, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_ARRAY_LEN]   = { RUN_CODE, WRITE_SCALAR, READ_WHOLE, USE_NONE },
  [PUDU_OP_STR_LEN]     = { RUN_CODE, WRITE_SCALAR, READ_WHOLE, USE_NONE },
  [PUDU_OP_STR_EQ]      = PLAN_BINARY(READ_WHOLE, WRITE_SCALAR),
  [PUDU_OP_ARRAY_SET]   = { RUN_CODE, CHANGE_WHOLE, READ_SCALAR, READ_ANY },
  [PUDU_OP_FSQRT]       = { RUN_CODE, WRITE_FLOAT, READ_FLOAT, USE_NONE },
  [PUDU_OP_FABS]        = { RUN_CODE, WRITE_FLOAT, READ_FLOAT, USE_NONE },
  [PUDU_OP_ARRAY_PUSH]  = { RUN_EITHER, CHANGE_WHOLE, READ_ANY, USE_NONE },
  [PUDU_OP_MAKE_VARIANT] = { RUN_CODE, WRITE_WHOLE, USE_NONE, READ_ANY },
  [PUDU_OP_GET_TAG]     = { RUN_CODE, WRITE_SCALAR, READ_WHOLE, USE_NONE },
  [PUDU_OP_GET_PAYLOAD] = { RUN_CODE, WRITE_NAMED, READ_WHOLE, USE_NONE },
  [PUDU_OP_CHECK_RANGE] = { RUN_CODE, READ_SCALAR, USE_NONE, USE_NONE },
  [PUDU_OP_WRAP]        = { RUN_CODE, WRITE_SCALAR, READ_SCALAR, USE_NONE },
  [PUDU_OP_SHIFT_CHECK] = { RUN_CODE, USE_NONE, READ_SCALAR, USE_NONE },
  [PUDU_OP_UADD]        = PLAN_WORDS2,
  [PUDU_OP_USUB]        = PLAN_WORDS2,
  [PUDU_OP_UMUL]        = PLAN_WORDS2,
  [PUDU_OP_UDIV]        = PLAN_WORDS2,
  [PUDU_OP_UREM]        = PLAN_WORDS2,
  [PUDU_OP_UCMP_LT]     = PLAN_WORDS2,
  [PUDU_OP_UCMP_LE]     = PLAN_WORDS2,
  [PUDU_OP_USHR]        = PLAN_WORDS2,
  [PUDU_OP_MAP_GET]     = { RUN_CALL, WRITE_WHOLE, READ_WHOLE, READ_ANY },
  [PUDU_OP_MAP_INSERT]  = { RUN_CALL, CHANGE_WHOLE, READ_ANY, READ_ANY },
  [PUDU_OP_MAP_CONTAINS] = { RUN_CALL, WRITE_SCALAR, READ_WHOLE, READ_ANY },
  [PUDU_OP_MAP_REMOVE]  = { RUN_CALL, CHANGE_WHOLE, READ_ANY, USE_NONE },
  [PUDU_OP_MAP_SIZE]    = { RUN_CALL, WRITE_SCALAR, READ_WHOLE, USE_NONE },
  [PUDU_OP_ARRAY_POP]   = { RUN_CALL, CHANGE_WHOLE, USE_NONE, USE_NONE },
  [PUDU_OP_STR_CONCAT]  = { RUN_CALL, WRITE_WHOLE, READ_WHOLE, READ_WHOLE },
  [PUDU_OP_ARRAY_COPY]  = { RUN_CALL, CHANGE_WHOLE, USE_NONE, USE_NONE },
  [PUDU_OP_BYTES_AT]    = { RUN_CODE, WRITE_WHOLE, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_VARIANT_EQ]  = PLAN_BINARY(READ_WHOLE, WRITE_SCALAR),
  [PUDU_OP_STR_OF]      = { RUN_CALL, WRITE_WHOLE, READ_SCALAR, USE_NONE },
  [PUDU_OP_STR_SCALARS] = { RUN_CALL, WRITE_SCALAR, READ_WHOLE, USE_NONE },
  [PUDU_OP_ARENA_MARK]  = { RUN_CODE, WRITE_SCALAR, USE_NONE, USE_NONE },
  [PUDU_OP_ARENA_RESET] = { RUN_EITHER, USE_NONE, READ_SCALAR, USE_NONE },
  [PUDU_OP_GET_VARIANT_FIELD] = { RUN_CODE, WRITE_NAMED, READ_WHOLE, USE_NONE },
  [PUDU_OP_STR_TO_INT]  = { RUN_CALL, WRITE_WHOLE, READ_WHOLE, USE_NONE },
  [PUDU_OP_VIEW_ITEM]   = { RUN_CODE, WRITE_NAMED, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_VIEW_FIELD]  = { RUN_CODE, WRITE_NAMED, READ_WHOLE, USE_NONE },
  [PUDU_OP_KEEP_ITEM]   = { RUN_CODE, WRITE_NAMED, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_KEEP_FIELD]  = { RUN_CODE, WRITE_NAMED, READ_WHOLE, USE_NONE },
  [PUDU_OP_OWN_ITEM]    = { RUN_EITHER, WRITE_WHOLE, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_OWN_FIELD]   = { RUN_EITHER, WRITE_WHOLE, READ_WHOLE, USE_NONE },
  [PUDU_OP_PUT_ITEM]    = { RUN_CODE, CHANGE_WHOLE, READ_SCALAR, READ_WHOLE },
  [PUDU_OP_PUT_FIELD]   = { RUN_CODE, CHANGE_WHOLE, USE_NONE, READ_WHOLE },
  [PUDU_OP_STR_PUT_SIGNED]    = { RUN_CALL, WRITE_WHOLE, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_STR_PUT_UNSIGNED]  = { RUN_CALL, WRITE_WHOLE, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_STR_PUT_BOOL]      = { RUN_CALL, WRITE_WHOLE, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_STR_PUT_CHARACTER] = { RUN_CALL, WRITE_WHOLE, READ_WHOLE, READ_SCALAR },
  [PUDU_OP_ARRAY_OWN]   = { RUN_EITHER, CHANGE_WHOLE, CHANGE_SCALAR, USE_NONE },
  [PUDU_OP_ROUND]       = { RUN_CODE, WRITE_FLOAT, READ_FLOAT, USE_NONE },
  [PUDU_OP_INT_TO_FLOAT] = { RUN_CODE, WRITE_FLOAT, READ_SCALAR, USE_NONE }, [PUDU_OP_BITS_FLOAT] = { RUN_CODE, WRITE_FLOAT, READ_SCALAR, USE_NONE },
  [PUDU_OP_FLOAT_TO_INT] = { RUN_CODE, WRITE_SCALAR, READ_FLOAT, USE_NONE }, [PUDU_OP_FLOAT_BITS] = { RUN_CODE, WRITE_SCALAR, READ_FLOAT, USE_NONE },
  [PUDU_OP_MATH]        = { RUN_CALL, WRITE_FLOAT, READ_FLOAT, READ_FLOAT },
};

/* What a register was seen to hold; more than one keeps it in its slot. */
enum { HOLDS_SCALAR = 1, HOLDS_FLOAT = 2, HOLDS_WHOLE = 4 };

typedef struct {
  uint32_t len;
  uint8_t  holds[PLAN_MAX_REGS];
  uint8_t  home[PLAN_MAX_REGS];     /* a hardware register, or PLAN_IN_SLOT */
  uint16_t reads[PLAN_MAX_REGS];
  uint32_t weight[PLAN_MAX_REGS];
  uint16_t from[PLAN_MAX_REGS];     /* the first and last instruction its value matters at */
  uint16_t to[PLAN_MAX_REGS];
  uint16_t next_in[PLAN_MAX_REGS];  /* the next register with the same home */
  uint16_t first_in[PLAN_HARDWARE];
  uint8_t  is_read_back[PLAN_MAX_REGS];
  uint32_t read_back;               /* hardware registers whose words the caller reads */
  uint8_t  is_target[PLAN_MAX_CODE];
  uint8_t  is_back_target[PLAN_MAX_CODE];
  uint8_t  depth[PLAN_MAX_CODE];
  uint32_t ahead[PLAN_MAX_CODE];    /* hold a word their slot lacks, on some way here */
  uint32_t wanted[PLAN_MAX_CODE];   /* read, or stored at the end, before being written */
  uint32_t kept[PLAN_MAX_CODE];     /* as `wanted`, had every slot to be right at the end */
} plan_t;

static inline uint32_t plan_width(uint8_t op) {
  return op == PUDU_OP_LOAD_IMM ? 2U : 1U;
}

static inline int plan_is_branch(uint8_t op) {
  return op == PUDU_OP_JZ || op == PUDU_OP_JNZ || op == PUDU_OP_JMP || op == PUDU_OP_LOOP_BACK;
}

/* What a use tells of its register; a named write asks the instruction. */
static inline uint8_t plan_tells(uint8_t use, uint64_t word) {
  static const uint8_t tells[] = {
    [USE_NONE] = 0, [READ_SCALAR] = HOLDS_SCALAR, [READ_FLOAT] = HOLDS_FLOAT, [READ_WHOLE] = HOLDS_WHOLE,
    [READ_ANY] = 0, [WRITE_SCALAR] = HOLDS_SCALAR, [WRITE_FLOAT] = HOLDS_FLOAT, [WRITE_WHOLE] = HOLDS_WHOLE,
    [WRITE_COPY] = 0, [WRITE_NAMED] = HOLDS_WHOLE, [CHANGE_SCALAR] = HOLDS_SCALAR, [CHANGE_WHOLE] = HOLDS_WHOLE
  };
  if (use == WRITE_NAMED && PUDU_DECODE_NAMED(word) == PUDU_NAMED_SCALAR) return HOLDS_SCALAR;
  if (use == WRITE_NAMED && PUDU_DECODE_NAMED(word) == PUDU_NAMED_FLOAT) return HOLDS_FLOAT;
  return tells[use];
}

static inline int plan_reads(uint8_t use) {
  return (use >= READ_SCALAR && use <= READ_ANY) || use >= CHANGE_SCALAR;
}

static inline int plan_writes(uint8_t use) { return use >= WRITE_SCALAR; }

/* The register whose value a hardware register holds at an instruction. */
static inline uint16_t plan_holder(const plan_t *p, uint32_t hw, uint32_t pc) {
  uint16_t reg = p->first_in[hw];
  while (reg != PLAN_NOWHERE && (pc < p->from[reg] || pc > p->to[reg])) reg = p->next_in[reg];
  return reg;
}

/* The hardware registers an instruction reads and writes. */
static void plan_touches(const plan_t *p, uint64_t word, uint32_t *reads, uint32_t *writes) {
  const plan_op_t *op = &plan_ops[PUDU_DECODE_OP(word)];
  uint16_t regs[3] = { PUDU_DECODE_DST(word), PUDU_DECODE_SRC1(word), PUDU_DECODE_SRC2(word) };
  uint8_t uses[3] = { op->dst, op->s1, op->s2 };
  *reads = 0U;
  *writes = 0U;
  for (int i = 0; i < 3; i++) {
    if (uses[i] == USE_NONE || p->home[regs[i]] == PLAN_IN_SLOT) continue;
    uint32_t bit = 1U << p->home[regs[i]];
    if (plan_reads(uses[i])) *reads |= bit;
    if (plan_writes(uses[i])) *writes |= bit;
  }
  if (PUDU_DECODE_OP(word) != PUDU_OP_MAKE_RECORD) return;
  for (uint32_t i = 0; i < regs[2]; i++) {
    uint8_t home = p->home[regs[1] + i];
    if (home != PLAN_IN_SLOT) *reads |= 1U << home;
  }
}

/* The field an instruction names in its own word, or 0. */
static inline uint32_t plan_field(uint64_t word) {
  switch (PUDU_DECODE_OP(word)) {
    case PUDU_OP_GET_FIELD: case PUDU_OP_GET_VARIANT_FIELD:
    case PUDU_OP_VIEW_FIELD: case PUDU_OP_KEEP_FIELD: case PUDU_OP_OWN_FIELD:
      return PUDU_DECODE_SRC2(word);
    case PUDU_OP_SET_FIELD: case PUDU_OP_PUT_FIELD:
      return PUDU_DECODE_SRC1(word);
    default: return 0U;
  }
}

/* Reads the region once: its length, its jumps, and what each register holds.
   0 when it cannot run as machine code. */
static int plan_scan(plan_t *p, const uint64_t *code) {
  uint32_t pc = 0;
  for (;;) {
    if (pc >= PLAN_MAX_CODE - 1U) return 0;
    uint64_t word = code[pc];
    uint8_t op = PUDU_DECODE_OP(word);
    if (op >= PUDU_OP_COUNT || plan_ops[op].run == RUN_NOT) return 0;
    uint16_t regs[3] = { PUDU_DECODE_DST(word), PUDU_DECODE_SRC1(word), PUDU_DECODE_SRC2(word) };
    uint8_t uses[3] = { plan_ops[op].dst, plan_ops[op].s1, plan_ops[op].s2 };
    for (int i = 0; i < 3; i++) {
      if (uses[i] == USE_NONE) continue;
      if (regs[i] >= PLAN_MAX_REGS) return 0;
      p->holds[regs[i]] |= plan_tells(uses[i], word);
      if (plan_reads(uses[i])) p->reads[regs[i]]++;
    }
    if (op == PUDU_OP_MAKE_RECORD) {
      if ((uint32_t)regs[1] + regs[2] > PLAN_MAX_REGS) return 0;
      for (uint32_t i = 0; i < regs[2]; i++) p->reads[regs[1] + i]++;
    }
    if (plan_field(word) >= PLAN_MAX_FIELDS) return 0;
    if (op == PUDU_OP_CHECK_RANGE && regs[1] >= PUDU_RANGE_COUNT) return 0;
    if (op == PUDU_OP_WRAP && regs[2] >= PUDU_RANGE_COUNT) return 0;
    if (op == PUDU_OP_ROUND && regs[2] >= PUDU_ROUND_COUNT) return 0;
    if (op == PUDU_OP_SHIFT_CHECK && regs[2] > 64U) return 0;
    if (plan_is_branch(op)) {
      if (regs[2] >= PLAN_MAX_CODE) return 0;
      p->is_target[regs[2]] = 1U;
      if (op == PUDU_OP_LOOP_BACK) {
        p->is_back_target[regs[2]] = 1U;
        for (uint32_t i = regs[2]; i <= pc; i++) if (p->depth[i] < 6U) p->depth[i]++;
      }
    }
    pc += plan_width(op);
    if (op == PUDU_OP_HALT) break;
  }
  p->len = pc;
  for (uint32_t i = pc; i < PLAN_MAX_CODE; i++) if (p->is_target[i]) return 0;
  return 1;
}

/* A copy holds what it copies, and the other way round. */
static void plan_copies(plan_t *p, const uint64_t *code) {
  for (int changed = 1; changed;) {
    changed = 0;
    for (uint32_t pc = 0; pc < p->len; pc += plan_width(PUDU_DECODE_OP(code[pc]))) {
      if (PUDU_DECODE_OP(code[pc]) != PUDU_OP_MOV) continue;
      uint8_t *to = &p->holds[PUDU_DECODE_DST(code[pc])], *from = &p->holds[PUDU_DECODE_SRC1(code[pc])];
      uint8_t both = (uint8_t)(*to | *from);
      if (*to != both || *from != both) { *to = both; *from = both; changed = 1; }
    }
  }
}

/* Whether an instruction only answers the branch right after it, so its answer
   is never put in a register. */
static int plan_joins(const plan_t *p, const uint64_t *code, uint32_t pc) {
  uint8_t op = PUDU_DECODE_OP(code[pc]);
  int compares = (op >= PUDU_OP_CMP_LT && op <= PUDU_OP_NOT) || (op >= PUDU_OP_FCMP_LT && op <= PUDU_OP_FCMP_EQ)
    || op == PUDU_OP_UCMP_LT || op == PUDU_OP_UCMP_LE || op == PUDU_OP_VARIANT_EQ;
  if (!compares) return 0;
  uint64_t next = code[pc + 1U];
  uint8_t then = PUDU_DECODE_OP(next);
  uint16_t dst = PUDU_DECODE_DST(code[pc]);
  return (then == PUDU_OP_JZ || then == PUDU_OP_JNZ) && PUDU_DECODE_SRC1(next) == dst
    && !p->is_target[pc + 1U] && p->reads[dst] == 1U && !p->is_read_back[dst];
}

/* An instruction's registers, those it reads before those it writes. */
typedef struct { uint16_t reg; uint8_t reads, writes; } plan_touch_t;

static uint32_t plan_operands(uint64_t word, plan_touch_t *out) {
  const plan_op_t *op = &plan_ops[PUDU_DECODE_OP(word)];
  uint16_t regs[3] = { PUDU_DECODE_SRC1(word), PUDU_DECODE_SRC2(word), PUDU_DECODE_DST(word) };
  uint8_t uses[3] = { op->s1, op->s2, op->dst };
  uint32_t count = 0;
  for (int i = 0; i < 3; i++) {
    if (uses[i] != USE_NONE) out[count++] = (plan_touch_t){ regs[i], (uint8_t)plan_reads(uses[i]), (uint8_t)plan_writes(uses[i]) };
  }
  return count;
}

/* Widens a register's span to the whole of a loop that uses it, unless every
   turn writes it first and nothing outside the loop uses it. */
static int plan_loop_spans(plan_t *p, const uint64_t *code, uint32_t head, uint32_t back, uint16_t *seen, uint16_t stamp) {
  int changed = 0;
  for (uint32_t pc = head; pc <= back; pc += plan_width(PUDU_DECODE_OP(code[pc]))) {
    plan_touch_t touched[3];
    uint32_t count = plan_operands(code[pc], touched), fields = 0U, first = 0U;
    if (PUDU_DECODE_OP(code[pc]) == PUDU_OP_MAKE_RECORD) { first = PUDU_DECODE_SRC1(code[pc]); fields = PUDU_DECODE_SRC2(code[pc]); }
    for (uint32_t i = 0; i < fields + count; i++) {
      uint16_t reg = i < fields ? (uint16_t)(first + i) : touched[i - fields].reg;
      int reads = i < fields || touched[i - fields].reads;
      if (seen[reg] == stamp) continue;
      seen[reg] = stamp;
      if (!reads && p->from[reg] >= head && p->to[reg] <= back) continue;
      if (p->from[reg] > head) { p->from[reg] = (uint16_t)head; changed = 1; }
      if (p->to[reg] < back) { p->to[reg] = (uint16_t)back; changed = 1; }
    }
  }
  return changed;
}

/* The span of each register: from where its value is first there to where it is
   last read, in the order of the code. One read before it is written came with
   the region, and one the caller reads back matters to the end. */
static void plan_spans(plan_t *p, const uint64_t *code) {
  uint16_t seen[PLAN_MAX_REGS];
  uint32_t last = p->len - 1U;
  uint16_t before = PUDU_DECODE_DST(code[last]), more = PUDU_DECODE_SRC1(code[last]);
  memset(p->from, 0xFF, sizeof p->from);
  for (uint32_t pc = 0; pc < p->len; pc += plan_width(PUDU_DECODE_OP(code[pc]))) {
    plan_touch_t touched[3];
    uint32_t count = plan_operands(code[pc], touched);
    if (PUDU_DECODE_OP(code[pc]) == PUDU_OP_MAKE_RECORD) {
      for (uint32_t i = 0; i < PUDU_DECODE_SRC2(code[pc]); i++) {
        uint16_t reg = (uint16_t)(PUDU_DECODE_SRC1(code[pc]) + i);
        if (p->from[reg] == PLAN_NOWHERE) p->from[reg] = 0U;
        p->to[reg] = (uint16_t)pc;
      }
    }
    for (uint32_t i = 0; i < count; i++) {
      uint16_t reg = touched[i].reg;
      if (p->from[reg] == PLAN_NOWHERE) p->from[reg] = touched[i].reads ? 0U : (uint16_t)pc;
      p->to[reg] = (uint16_t)pc;
      if (touched[i].writes && (before == 0U || reg < before || reg == more)) p->is_read_back[reg] = 1U;
    }
  }
  for (uint32_t reg = 0; reg < PLAN_MAX_REGS; reg++) {
    if (p->is_read_back[reg]) { p->from[reg] = 0U; p->to[reg] = (uint16_t)last; }
  }
  memset(seen, 0, sizeof seen);
  uint16_t stamp = 0U;
  for (int changed = 1; changed && stamp < UINT16_MAX - PLAN_MAX_CODE;) {
    changed = 0;
    for (uint32_t pc = 0; pc < p->len; pc += plan_width(PUDU_DECODE_OP(code[pc]))) {
      uint8_t op = PUDU_DECODE_OP(code[pc]);
      if (plan_is_branch(op) && PUDU_DECODE_SRC2(code[pc]) <= pc) {
        changed |= plan_loop_spans(p, code, PUDU_DECODE_SRC2(code[pc]), pc, seen, ++stamp);
      }
    }
  }
}

/* Puts a register in the first hardware register free over its span. */
static void plan_home(plan_t *p, uint16_t reg) {
  uint32_t first = p->holds[reg] == HOLDS_FLOAT ? PLAN_WORDS : 0U;
  for (uint32_t hw = first; hw < first + PLAN_WORDS; hw++) {
    uint16_t other = p->first_in[hw];
    while (other != PLAN_NOWHERE && (p->from[reg] > p->to[other] || p->to[reg] < p->from[other])) other = p->next_in[other];
    if (other != PLAN_NOWHERE) continue;
    p->home[reg] = (uint8_t)hw;
    p->next_in[reg] = p->first_in[hw];
    p->first_in[hw] = reg;
    if (p->is_read_back[reg]) p->read_back |= 1U << hw;
    return;
  }
}

/* Gives the hardware registers to the scalars used most, a use inside a loop
   counting for more the deeper the loop. */
static void plan_homes(plan_t *p, const uint64_t *code) {
  uint16_t seen[PLAN_MAX_REGS];
  uint32_t count = 0;
  for (uint32_t pc = 0; pc < p->len; pc += plan_width(PUDU_DECODE_OP(code[pc]))) {
    if (plan_joins(p, code, pc)) p->holds[PUDU_DECODE_DST(code[pc])] = 0U;
  }
  for (uint32_t pc = 0; pc < p->len; pc += plan_width(PUDU_DECODE_OP(code[pc]))) {
    plan_touch_t touched[3];
    uint32_t touches = plan_operands(code[pc], touched);
    for (uint32_t i = 0; i < touches; i++) {
      uint16_t reg = touched[i].reg;
      if (p->holds[reg] != HOLDS_SCALAR && p->holds[reg] != HOLDS_FLOAT) continue;
      if (p->weight[reg] == 0U) seen[count++] = reg;
      uint32_t more = 1U << (3U * p->depth[pc]);
      p->weight[reg] = p->weight[reg] > UINT32_MAX - more ? UINT32_MAX : p->weight[reg] + more;
    }
  }
  memset(p->home, PLAN_IN_SLOT, sizeof p->home);
  memset(p->first_in, 0xFF, sizeof p->first_in);
  while (count > 0U) {
    uint32_t best = 0U;
    for (uint32_t i = 1; i < count; i++) if (p->weight[seen[i]] > p->weight[seen[best]]) best = i;
    plan_home(p, seen[best]);
    seen[best] = seen[--count];
  }
}

/* What stands ahead of its slot where each instruction begins. */
static void plan_ahead(plan_t *p, const uint64_t *code) {
  for (int changed = 1; changed;) {
    changed = 0;
    uint32_t now = 0U;
    for (uint32_t pc = 0; pc < p->len; pc += plan_width(PUDU_DECODE_OP(code[pc]))) {
      uint8_t op = PUDU_DECODE_OP(code[pc]);
      uint32_t reads, writes;
      if (now & ~p->ahead[pc]) { p->ahead[pc] |= now; changed = 1; }
      plan_touches(p, code[pc], &reads, &writes);
      now = plan_ops[op].run == RUN_CALL ? 0U : (p->ahead[pc] | writes);
      if (plan_is_branch(op)) {
        uint32_t *there = &p->ahead[PUDU_DECODE_SRC2(code[pc])];
        if (now & ~*there) { *there |= now; changed = 1; }
        if (op == PUDU_OP_JMP || op == PUDU_OP_LOOP_BACK) now = 0U;
      }
    }
  }
}

/* The hardware registers whose words are put in their slots before a call. */
static inline uint32_t plan_saved(const plan_t *p, uint32_t pc, uint32_t reads, uint32_t writes, uint32_t kept_after) {
  return p->ahead[pc] & (reads | (kept_after & ~writes));
}

/* The hardware registers whose words are put in their slots at the end. */
static inline uint32_t plan_returned(const plan_t *p, uint32_t pc) { return p->ahead[pc] & p->read_back; }

/* One backward step for both sets, from what holds after the instruction. */
static void plan_before(const plan_t *p, const uint64_t *code, uint32_t pc, uint32_t wanted, uint32_t kept,
                        uint32_t *wanted_in, uint32_t *kept_in) {
  uint8_t op = PUDU_DECODE_OP(code[pc]);
  uint32_t reads, writes;
  plan_touches(p, code[pc], &reads, &writes);
  if (op == PUDU_OP_HALT) { *wanted_in = plan_returned(p, pc); *kept_in = p->read_back; return; }
  *kept_in = (kept & ~writes) | reads;
  *wanted_in = plan_ops[op].run == RUN_CALL ? plan_saved(p, pc, reads, writes, kept) : ((wanted & ~writes) | reads);
}

/* The sets that hold after an instruction: those before whatever may follow. */
static void plan_after(const plan_t *p, const uint64_t *code, uint32_t pc, uint32_t *wanted, uint32_t *kept) {
  uint8_t op = PUDU_DECODE_OP(code[pc]);
  uint32_t next = pc + plan_width(op);
  *wanted = 0U;
  *kept = 0U;
  if (op == PUDU_OP_HALT) return;
  if (op != PUDU_OP_JMP && op != PUDU_OP_LOOP_BACK) { *wanted = p->wanted[next]; *kept = p->kept[next]; }
  if (plan_is_branch(op)) { *wanted |= p->wanted[PUDU_DECODE_SRC2(code[pc])]; *kept |= p->kept[PUDU_DECODE_SRC2(code[pc])]; }
}

static void plan_wanted(plan_t *p, const uint64_t *code) {
  uint16_t at[PLAN_MAX_CODE];
  uint32_t count = 0;
  for (uint32_t pc = 0; pc < p->len; pc += plan_width(PUDU_DECODE_OP(code[pc]))) at[count++] = (uint16_t)pc;
  for (int changed = 1; changed;) {
    changed = 0;
    for (uint32_t i = count; i-- > 0U;) {
      uint32_t wanted, kept, wanted_in, kept_in;
      plan_after(p, code, at[i], &wanted, &kept);
      plan_before(p, code, at[i], wanted, kept, &wanted_in, &kept_in);
      if (wanted_in == p->wanted[at[i]] && kept_in == p->kept[at[i]]) continue;
      p->wanted[at[i]] = wanted_in;
      p->kept[at[i]] = kept_in;
      changed = 1;
    }
  }
}

/* Fills a cleared plan; 0 when the region cannot run as machine code. */
static int plan_region(plan_t *p, const uint64_t *code) {
  if (!plan_scan(p, code)) return 0;
  plan_copies(p, code);
  plan_spans(p, code);
  plan_homes(p, code);
  plan_ahead(p, code);
  plan_wanted(p, code);
  return 1;
}

#endif /* PUDU_VM_PLAN_H */
