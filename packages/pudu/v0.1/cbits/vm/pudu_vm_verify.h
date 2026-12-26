/*
 * Layer 1: pudu_vm_verify.h — Static bytecode verifier for Layer 0 Pudu VM.
 *
 * Validates before execution that:
 *   1. Stream is non-empty, within bounds, and ends with HALT or RET.
 *   2. Every opcode is within `max_op` (<= PUDU_OP_COUNT - 1).
 *   3. Every OP_LOAD_IMM has a following 64-bit immediate word inside `code_len`.
 *   4. Every register operand (`dst`, `src1`, `src2` when register) is `< reg_cap`.
 *   5. Every branch/call target (`JZ`, `JNZ`, `JMP`, `LOOP_BACK`, `CALL`, `TAILCALL`)
 *      lands on a valid instruction boundary (never out of bounds or inside an
 *      OP_LOAD_IMM immediate word).
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#ifndef PUDU_VM_VERIFY_H
#define PUDU_VM_VERIFY_H

#include "pudu_vm_isa.h"
#include <stdlib.h>
#include <string.h>

typedef enum {
  PUDU_VERIFY_OK              = 0,
  PUDU_VERIFY_EMPTY           = 1,
  PUDU_VERIFY_BAD_OP          = 2,
  PUDU_VERIFY_TRUNCATED_IMM   = 3,
  PUDU_VERIFY_BAD_REG         = 4,
  PUDU_VERIFY_BAD_TARGET      = 5,
  PUDU_VERIFY_NO_TERMINATOR   = 6,
  PUDU_VERIFY_OOM             = 7
} pudu_verify_status_t;

static inline int32_t pudu_vm_verify(
    const uint64_t * restrict code,
    uint32_t code_len,
    uint32_t reg_cap,
    uint32_t max_op)
{
  if (!code || code_len == 0U || reg_cap == 0U) return PUDU_VERIFY_EMPTY;
  if (max_op >= PUDU_OP_COUNT) max_op = PUDU_OP_COUNT - 1U;

  uint8_t stack_map[1024];
  uint8_t *is_insn = (code_len <= sizeof(stack_map))
    ? stack_map
    : (uint8_t *)malloc(code_len);
  if (!is_insn) return PUDU_VERIFY_OOM;
  memset(is_insn, 0, code_len);

  int32_t status = PUDU_VERIFY_OK;
  uint8_t last_op = 0xFFU;
  uint32_t pc = 0;

  /* Pass 1: validate opcodes, immediate words, and register indices. */
  while (pc < code_len) {
    is_insn[pc] = 1U;
    uint64_t w = code[pc];
    uint8_t op = PUDU_DECODE_OP(w);
    uint16_t dst = PUDU_DECODE_DST(w);
    uint16_t s1  = PUDU_DECODE_SRC1(w);
    uint16_t s2  = PUDU_DECODE_SRC2(w);
    last_op = op;

    if (op > max_op) { status = PUDU_VERIFY_BAD_OP; goto done; }

    if (op == PUDU_OP_LOAD_IMM) {
      if (pc + 1U >= code_len) { status = PUDU_VERIFY_TRUNCATED_IMM; goto done; }
      if ((uint32_t)dst >= reg_cap) { status = PUDU_VERIFY_BAD_REG; goto done; }
      pc += 2U;
      continue;
    }

    switch (op) {
      case PUDU_OP_HALT:
        break;
      case PUDU_OP_RET:
        if ((uint32_t)s1 >= reg_cap) { status = PUDU_VERIFY_BAD_REG; goto done; }
        break;
      case PUDU_OP_MOV:
      case PUDU_OP_NEG:
      case PUDU_OP_NOT:
      case PUDU_OP_BIT_NOT:
      case PUDU_OP_FNEG:
      case PUDU_OP_FSQRT:
      case PUDU_OP_FABS:
      case PUDU_OP_ARRAY_LEN:
      case PUDU_OP_STR_LEN:
      case PUDU_OP_STR_TO_INT:
      case PUDU_OP_ARRAY_PUSH:
      case PUDU_OP_GET_TAG:
      case PUDU_OP_GET_PAYLOAD:
        if ((uint32_t)dst >= reg_cap || (uint32_t)s1 >= reg_cap) {
          status = PUDU_VERIFY_BAD_REG; goto done;
        }
        break;
      case PUDU_OP_JZ:
      case PUDU_OP_JNZ:
        if ((uint32_t)s1 >= reg_cap) { status = PUDU_VERIFY_BAD_REG; goto done; }
        break;
      case PUDU_OP_JMP:
      case PUDU_OP_LOOP_BACK:
      case PUDU_OP_TAILCALL:
        break;
      case PUDU_OP_CALL:
        if ((uint32_t)dst >= reg_cap || s1 == 0U) { status = PUDU_VERIFY_BAD_REG; goto done; }
        break;
      case PUDU_OP_MAKE_RECORD:
        if ((uint32_t)dst >= reg_cap || (uint32_t)s1 + (uint32_t)s2 > reg_cap) {
          status = PUDU_VERIFY_BAD_REG; goto done;
        }
        break;
      case PUDU_OP_GET_FIELD:
      case PUDU_OP_GET_VARIANT_FIELD:
      case PUDU_OP_VIEW_FIELD:
      case PUDU_OP_KEEP_FIELD:
      case PUDU_OP_OWN_FIELD:
      case PUDU_OP_STR_OF:
      case PUDU_OP_ROUND:
        if ((uint32_t)dst >= reg_cap || (uint32_t)s1 >= reg_cap) {
          status = PUDU_VERIFY_BAD_REG; goto done;
        }
        break;
      case PUDU_OP_SET_FIELD:
      case PUDU_OP_PUT_FIELD:
      case PUDU_OP_MAKE_VARIANT:
        if ((uint32_t)dst >= reg_cap || (uint32_t)s2 >= reg_cap) {
          status = PUDU_VERIFY_BAD_REG; goto done;
        }
        break;
      default:
        if ((uint32_t)dst >= reg_cap || (uint32_t)s1 >= reg_cap || (uint32_t)s2 >= reg_cap) {
          status = PUDU_VERIFY_BAD_REG; goto done;
        }
        break;
    }
    pc++;
  }

  if (last_op != PUDU_OP_HALT && last_op != PUDU_OP_RET) {
    status = PUDU_VERIFY_NO_TERMINATOR;
    goto done;
  }

  /* Pass 2: verify every branch/call target lands on a real instruction PC. */
  pc = 0;
  while (pc < code_len) {
    uint64_t w = code[pc];
    uint8_t op = PUDU_DECODE_OP(w);
    if (op == PUDU_OP_LOAD_IMM) { pc += 2U; continue; }
    if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ || op == PUDU_OP_JMP ||
        op == PUDU_OP_LOOP_BACK || op == PUDU_OP_CALL || op == PUDU_OP_TAILCALL) {
      uint32_t tgt = (uint32_t)PUDU_DECODE_SRC2(w);
      if (tgt >= code_len || !is_insn[tgt]) {
        status = PUDU_VERIFY_BAD_TARGET;
        goto done;
      }
    }
    pc++;
  }

done:
  if (is_insn != stack_map) free(is_insn);
  return status;
}

#endif
