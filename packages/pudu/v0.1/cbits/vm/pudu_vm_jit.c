/*
 * Layer 2: pudu_vm_jit.c — Zero-dependency direct ARM64 native machine-code
 * Tier-2 JIT compiler for Layer 0 Pudu VM bytecode.
 *
 * Translates flat 64-bit register bytecode (`pudu_vm_isa.h`) directly into
 * AArch64 machine code in microseconds with exact overflow, divide-by-zero,
 * step-limit, and call-depth fault semantics. Falls back cleanly to Tier-1
 * computed-goto (`pudu_vm_core.c`) on non-ARM64 targets or if JIT allocation
 * is unavailable.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#include "pudu_vm_isa.h"

#if defined(__aarch64__) && (defined(__APPLE__) || defined(__linux__))

#include <pthread.h>
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#if defined(__APPLE__)
#include <libkern/OSCacheControl.h>
#endif

#define JIT_MAX_INSNS 16384U
#define JIT_BUF_BYTES (JIT_MAX_INSNS * 4U)
#define JIT_MAX_BC    4096U

typedef struct {
  uint32_t *buf;
  uint32_t  len;
  int       oom;
} jit_emit_t;

typedef struct {
  uint32_t insn_idx;
  uint32_t target_bc;
  uint8_t  kind; /* 0 = B, 1 = CBZ, 2 = CBNZ, 3 = BL, 4 = B.cond */
  uint8_t  reg;  /* reg for CBZ/CBNZ, cond for B.cond */
} jit_patch_t;

static inline void emit32(jit_emit_t *e, uint32_t w) {
  if (PUDU_UNLIKELY(e->len >= JIT_MAX_INSNS)) { e->oom = 1; return; }
  e->buf[e->len++] = w;
}

/* ARM64 instruction encoders (A64). */
static inline uint32_t a64_ldr_x19(uint8_t rt, uint16_t reg) {
  return 0xF9400260U | (((uint32_t)(reg & 0xFFFU)) << 10) | (rt & 31U);
}
static inline uint32_t a64_str_x19(uint8_t rt, uint16_t reg) {
  return 0xF9000260U | (((uint32_t)(reg & 0xFFFU)) << 10) | (rt & 31U);
}
static inline uint32_t a64_adds(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0xAB000000U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_subs(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0xEB000000U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_add_imm(uint8_t rd, uint8_t rn, uint16_t imm12) {
  return 0x91000000U | (((uint32_t)(imm12 & 0xFFFU)) << 10) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_sub_imm(uint8_t rd, uint8_t rn, uint16_t imm12) {
  return 0xD1000000U | (((uint32_t)(imm12 & 0xFFFU)) << 10) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_mul(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0x9B007C00U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_smulh(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0x9B407C00U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_sdiv(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0x9AC00C00U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_msub(uint8_t rd, uint8_t rn, uint8_t rm, uint8_t ra) {
  return 0x9B008000U | ((uint32_t)rm << 16) | ((uint32_t)ra << 10) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_and(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0x8A000000U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_orr(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0xAA000000U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_eor(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0xCA000000U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_mvn(uint8_t rd, uint8_t rm) {
  return 0xAA2003E0U | ((uint32_t)rm << 16) | rd;
}
static inline uint32_t a64_lslv(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0x9AC02000U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_asrv(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0x9AC02800U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_cmp(uint8_t rn, uint8_t rm) {
  return 0xEB00001FU | ((uint32_t)rm << 16) | ((uint32_t)rn << 5);
}
static inline uint32_t a64_cmp_asr63(uint8_t rn, uint8_t rm) {
  return 0xEB80FC1FU | ((uint32_t)rm << 16) | ((uint32_t)rn << 5);
}
static inline uint32_t a64_cset(uint8_t rd, uint8_t cond) {
  return 0x9A9F07E0U | (((uint32_t)(cond ^ 1U)) << 12) | rd;
}
static inline uint32_t a64_b_cond(uint8_t cond, int32_t off) {
  return 0x54000000U | ((((uint32_t)off) & 0x7FFFFU) << 5) | (cond & 15U);
}
static inline uint32_t a64_cbz(uint8_t rt, int32_t off) {
  return 0xB4000000U | ((((uint32_t)off) & 0x7FFFFU) << 5) | (rt & 31U);
}
static inline uint32_t a64_cbnz(uint8_t rt, int32_t off) {
  return 0xB5000000U | ((((uint32_t)off) & 0x7FFFFU) << 5) | (rt & 31U);
}
static inline uint32_t a64_b(int32_t off) {
  return 0x14000000U | (((uint32_t)off) & 0x3FFFFFFU);
}
static inline uint32_t a64_bl(int32_t off) {
  return 0x94000000U | (((uint32_t)off) & 0x3FFFFFFU);
}
static inline uint32_t a64_movz(uint8_t rd, uint16_t imm16, uint8_t hw) {
  return 0xD2800000U | (((uint32_t)hw) << 21) | (((uint32_t)imm16) << 5) | rd;
}
static inline uint32_t a64_movk(uint8_t rd, uint16_t imm16, uint8_t hw) {
  return 0xF2800000U | (((uint32_t)hw) << 21) | (((uint32_t)imm16) << 5) | rd;
}

static void emit_mov_imm64(jit_emit_t *e, uint8_t rd, uint64_t v) {
  emit32(e, a64_movz(rd, (uint16_t)(v & 0xFFFFU), 0));
  if ((v >> 16) & 0xFFFFU) emit32(e, a64_movk(rd, (uint16_t)((v >> 16) & 0xFFFFU), 1));
  if ((v >> 32) & 0xFFFFU) emit32(e, a64_movk(rd, (uint16_t)((v >> 32) & 0xFFFFU), 2));
  if ((v >> 48) & 0xFFFFU) emit32(e, a64_movk(rd, (uint16_t)((v >> 48) & 0xFFFFU), 3));
}

/* Epilogue helper: restore x19..x22, x29, x30 and return w0. */
static void emit_epilogue(jit_emit_t *e) {
  emit32(e, 0xA8C15BF5U); /* LDP x21, x22, [sp], #16 */
  emit32(e, 0xA8C153F3U); /* LDP x19, x20, [sp], #16 */
  emit32(e, 0xA8C17BFDU); /* LDP x29, x30, [sp], #16 */
  emit32(e, 0xD65F03C0U); /* RET */
}

/* Emit inline fault return: *x21 = bc_pc; w0 = fault_code; epilogue. */
static void emit_fault_ret(jit_emit_t *e, uint32_t bc_pc, uint32_t fault_code) {
  emit32(e, a64_movz(9, (uint16_t)(bc_pc & 0xFFFFU), 0));
  emit32(e, 0xB90002A9U); /* STR w9, [x21] */
  emit32(e, a64_movz(0, (uint16_t)fault_code, 0));
  emit_epilogue(e);
}

/* Helper: emit a forward conditional/unconditional branch and patch it at target. */
#define JIT_SKIP_IF(cond_code, body) do { \
    uint32_t br_idx_ = e.len; \
    emit32(&e, 0); \
    body; \
    e.buf[br_idx_] = a64_b_cond((cond_code), (int32_t)(e.len - br_idx_)); \
  } while (0)

#define JIT_SKIP_CBNZ(reg_num, body) do { \
    uint32_t br_idx_ = e.len; \
    emit32(&e, 0); \
    body; \
    e.buf[br_idx_] = a64_cbnz((reg_num), (int32_t)(e.len - br_idx_)); \
  } while (0)

static uint32_t *jit_acquire_buf(void) {
  static _Thread_local uint32_t *tls_buf = NULL;
  if (PUDU_LIKELY(tls_buf != NULL)) return tls_buf;
  int flags = MAP_PRIVATE | MAP_ANON;
#if defined(MAP_JIT)
  flags |= MAP_JIT;
#endif
  void *mem = mmap(NULL, JIT_BUF_BYTES, PROT_READ | PROT_WRITE | PROT_EXEC, flags, -1, 0);
  if (mem == MAP_FAILED) return NULL;
  tls_buf = (uint32_t *)mem;
  return tls_buf;
}

static inline void jit_begin_write(void) {
#if defined(__APPLE__)
  pthread_jit_write_protect_np(0);
#endif
}

static inline void jit_end_write(void *buf, size_t bytes) {
#if defined(__APPLE__)
  pthread_jit_write_protect_np(1);
  sys_icache_invalidate(buf, bytes);
#else
  __builtin___clear_cache((char *)buf, (char *)buf + bytes);
#endif
}

typedef int32_t (*pudu_jit_loop_fn)(int64_t *regs, int64_t limit, int32_t *fault_pc);

/* Returns >= 0 (PuduVmFault) if executed via native ARM64 JIT, or -1 to fall back. */
int32_t pudu_vm_jit_exec(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    int32_t * restrict fault_pc)
{
  /* Measure bytecode length up to HALT and mark branch targets. */
  uint8_t is_target[JIT_MAX_BC];
  memset(is_target, 0, sizeof(is_target));
  uint32_t bc_len = 0;
  while (bc_len < JIT_MAX_BC) {
    uint64_t w = code[bc_len++];
    uint8_t op = PUDU_DECODE_OP(w);
    if (op == PUDU_OP_HALT) break;
    if (op == PUDU_OP_LOAD_IMM) { bc_len++; continue; }
    if (op > PUDU_OP_SHR) return -1;
    if (PUDU_DECODE_DST(w) >= 4096U || PUDU_DECODE_SRC1(w) >= 4096U) return -1;
    if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ || op == PUDU_OP_JMP || op == PUDU_OP_LOOP_BACK) {
      uint32_t tgt = PUDU_DECODE_SRC2(w);
      if (tgt < JIT_MAX_BC) is_target[tgt] = 1;
    } else if (PUDU_DECODE_SRC2(w) >= 4096U) {
      return -1;
    }
  }
  if (bc_len == 0 || bc_len >= JIT_MAX_BC) return -1;

  uint32_t *buf = jit_acquire_buf();
  if (!buf) return -1;

  uint32_t bc_to_a64[JIT_MAX_BC];
  jit_patch_t patches[JIT_MAX_BC];
  uint32_t patch_count = 0;

  jit_emit_t e = { buf, 0, 0 };
  jit_begin_write();

  /* Prologue: save x29,x30,x19..x22; x19=regs, x20=limit, x21=fault_pc, x22=0 */
  emit32(&e, 0xA9BF7BFDU); /* STP x29, x30, [sp, #-16]! */
  emit32(&e, 0xA9BF53F3U); /* STP x19, x20, [sp, #-16]! */
  emit32(&e, 0xA9BF5BF5U); /* STP x21, x22, [sp, #-16]! */
  emit32(&e, 0xAA0003F3U); /* MOV x19, x0 */
  emit32(&e, 0xAA0103F4U); /* MOV x20, x1 */
  emit32(&e, 0xAA0203F5U); /* MOV x21, x2 */
  emit32(&e, 0xD2800016U); /* MOV x22, #0 */

  uint32_t pc = 0;
  while (pc < bc_len && !e.oom) {
    bc_to_a64[pc] = e.len;
    uint64_t insn = code[pc];
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1  = PUDU_DECODE_SRC1(insn);
    uint16_t s2  = PUDU_DECODE_SRC2(insn);

    switch (op) {
      case PUDU_OP_HALT:
        emit32(&e, a64_movz(0, PUDU_VM_OK, 0));
        emit_epilogue(&e);
        pc++;
        break;
      case PUDU_OP_LOAD_IMM:
        emit_mov_imm64(&e, 9, code[pc + 1]);
        emit32(&e, a64_str_x19(9, dst));
        pc += 2;
        break;
      case PUDU_OP_MOV:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_str_x19(9, dst));
        pc++;
        break;
      case PUDU_OP_ADD:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_adds(11, 9, 10));
        JIT_SKIP_IF(7 /* VC */, { emit_fault_ret(&e, pc, PUDU_VM_OVERFLOW_ADD); });
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_SUB:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_subs(11, 9, 10));
        JIT_SKIP_IF(7 /* VC */, { emit_fault_ret(&e, pc, PUDU_VM_OVERFLOW_SUB); });
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_MUL:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_mul(11, 9, 10));
        emit32(&e, a64_smulh(12, 9, 10));
        emit32(&e, a64_cmp_asr63(12, 11));
        JIT_SKIP_IF(0 /* EQ */, { emit_fault_ret(&e, pc, PUDU_VM_OVERFLOW_MUL); });
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_DIV:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        JIT_SKIP_CBNZ(10, { emit_fault_ret(&e, pc, PUDU_VM_DIV_ZERO); });
        emit32(&e, 0xB100055FU); /* CMN x10, #1 */
        JIT_SKIP_IF(1 /* NE */, {
          emit_mov_imm64(&e, 12, 0x8000000000000000ULL);
          emit32(&e, a64_cmp(9, 12));
          JIT_SKIP_IF(1 /* NE */, { emit_fault_ret(&e, pc, PUDU_VM_OVERFLOW_DIV); });
        });
        emit32(&e, a64_sdiv(11, 9, 10));
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_REM: {
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        JIT_SKIP_CBNZ(10, { emit_fault_ret(&e, pc, PUDU_VM_DIV_ZERO); });
        emit32(&e, 0xB100055FU); /* CMN x10, #1 */
        uint32_t br_ne = e.len; emit32(&e, 0);
        emit32(&e, a64_movz(11, 0, 0));
        uint32_t br_done = e.len; emit32(&e, 0);
        e.buf[br_ne] = a64_b_cond(1 /* NE */, (int32_t)(e.len - br_ne));
        emit32(&e, a64_sdiv(12, 9, 10));
        emit32(&e, a64_msub(11, 12, 10, 9));
        e.buf[br_done] = a64_b((int32_t)(e.len - br_done));
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      }
      case PUDU_OP_NEG:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_subs(11, 31 /* XZR */, 9));
        JIT_SKIP_IF(7 /* VC */, { emit_fault_ret(&e, pc, PUDU_VM_OVERFLOW_NEG); });
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_CMP_LT:
      case PUDU_OP_CMP_LE:
      case PUDU_OP_CMP_GT:
      case PUDU_OP_CMP_GE:
      case PUDU_OP_CMP_EQ:
      case PUDU_OP_CMP_NE: {
        static const uint8_t conds[6] = { 0xB, 0xD, 0xC, 0xA, 0x0, 0x1 };
        uint8_t cond = conds[op - PUDU_OP_CMP_LT];
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_cmp(9, 10));
        if (pc + 1 < bc_len && !is_target[pc + 1]) {
          uint64_t nw = code[pc + 1];
          uint8_t nop = PUDU_DECODE_OP(nw);
          if ((nop == PUDU_OP_JZ || nop == PUDU_OP_JNZ) && PUDU_DECODE_SRC1(nw) == dst) {
            uint8_t bcond = (nop == PUDU_OP_JZ) ? (uint8_t)(cond ^ 1U) : cond;
            patches[patch_count++] = (jit_patch_t){ e.len, PUDU_DECODE_SRC2(nw), 4, bcond };
            emit32(&e, 0);
            pc += 2;
            break;
          }
        }
        emit32(&e, a64_cset(11, cond));
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      }
      case PUDU_OP_NOT:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_cmp(9, 31));
        emit32(&e, a64_cset(11, 0x0 /* EQ */));
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_JZ:
        emit32(&e, a64_ldr_x19(9, s1));
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 1, 9 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_JNZ:
        emit32(&e, a64_ldr_x19(9, s1));
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 2, 9 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_JMP:
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 0, 0 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_LOOP_BACK:
        if (limit >= 0) {
          emit32(&e, a64_add_imm(22, 22, 1));
          emit32(&e, a64_cmp(22, 20));
          JIT_SKIP_IF(0xD /* LE */, { emit_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT); });
        }
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 0, 0 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_BIT_AND:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_and(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_BIT_OR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_orr(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_BIT_XOR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_eor(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_BIT_NOT:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_mvn(11, 9)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_SHL:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_lslv(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_SHR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_asrv(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      default:
        e.oom = 1;
        break;
    }
  }

  if (e.oom) {
    jit_end_write(buf, 4);
    return -1;
  }

  /* Patch all branch targets. */
  for (uint32_t i = 0; i < patch_count; i++) {
    uint32_t from = patches[i].insn_idx;
    uint32_t tbc = patches[i].target_bc;
    if (tbc >= bc_len) { jit_end_write(buf, 4); return -1; }
    int32_t delta = (int32_t)bc_to_a64[tbc] - (int32_t)from;
    if (patches[i].kind == 0) buf[from] = a64_b(delta);
    else if (patches[i].kind == 1) buf[from] = a64_cbz(patches[i].reg, delta);
    else if (patches[i].kind == 2) buf[from] = a64_cbnz(patches[i].reg, delta);
    else if (patches[i].kind == 4) buf[from] = a64_b_cond(patches[i].reg, delta);
  }

  jit_end_write(buf, (size_t)e.len * 4U);

  pudu_jit_loop_fn fn = (pudu_jit_loop_fn)(void *)buf;
  return fn(regs, limit, fault_pc);
}

/* Epilogue helper for recursive call JIT: unwind to entry sp, restore x19..x26, x29, x30. */
static void emit_call_epilogue(jit_emit_t *e) {
  emit32(e, 0x9100031FU); /* MOV sp, x24 */
  emit32(e, 0xA8C16BF9U); /* LDP x25, x26, [sp], #16 */
  emit32(e, 0xA8C163F7U); /* LDP x23, x24, [sp], #16 */
  emit32(e, 0xA8C15BF5U); /* LDP x21, x22, [sp], #16 */
  emit32(e, 0xA8C153F3U); /* LDP x19, x20, [sp], #16 */
  emit32(e, 0xA8C17BFDU); /* LDP x29, x30, [sp], #16 */
  emit32(e, 0xD65F03C0U); /* RET */
}

static void emit_call_fault_ret(jit_emit_t *e, uint32_t bc_pc, uint32_t fault_code) {
  emit32(e, a64_movz(9, (uint16_t)(bc_pc & 0xFFFFU), 0));
  emit32(e, 0xB90002A9U); /* STR w9, [x21] */
  emit32(e, a64_movz(0, (uint16_t)fault_code, 0));
  emit_call_epilogue(e);
}

typedef int32_t (*pudu_jit_call_fn)(
    int64_t *regs, uint32_t reg_cap, uint32_t max_depth, int32_t *fault_pc);

/* Native ARM64 JIT for unboxed register-window recursive functions (`pudu_vm_exec_call`). */
int32_t pudu_vm_jit_exec_call(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    int32_t * restrict fault_pc)
{
  uint8_t is_target[JIT_MAX_BC];
  memset(is_target, 0, sizeof(is_target));
  uint32_t bc_len = 0;
  uint32_t max_target = 0;
  uint32_t max_stride = 0;
  while (bc_len < JIT_MAX_BC) {
    uint32_t cur = bc_len++;
    uint64_t w = code[cur];
    uint8_t op = PUDU_DECODE_OP(w);
    if (op == PUDU_OP_LOAD_IMM) {
      bc_len++;
      if (PUDU_DECODE_DST(w) >= 4096U) return -1;
      continue;
    }
    if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ || op == PUDU_OP_JMP || op == PUDU_OP_CALL) {
      uint32_t tgt = PUDU_DECODE_SRC2(w);
      if (tgt < JIT_MAX_BC) is_target[tgt] = 1;
      if (tgt > max_target) max_target = tgt;
      if (op == PUDU_OP_CALL) {
        uint32_t st = PUDU_DECODE_SRC1(w);
        if (st == 0 || st > 255U || PUDU_DECODE_DST(w) >= 4096U) return -1;
        if (st > max_stride) max_stride = st;
      }
      continue;
    }
    if ((op == PUDU_OP_HALT || op == PUDU_OP_RET) && cur >= max_target) break;
    if (op > PUDU_OP_SHR && op != PUDU_OP_RET) return -1;
    if (PUDU_DECODE_DST(w) >= 4096U || PUDU_DECODE_SRC1(w) >= 4096U) return -1;
    if (op != PUDU_OP_RET && PUDU_DECODE_SRC2(w) >= 4096U) return -1;
  }
  if (bc_len == 0 || bc_len >= JIT_MAX_BC) return -1;

  if (max_stride > 0) {
    uint32_t cap_depth = (reg_cap / max_stride > 1U) ? (reg_cap / max_stride - 1U) : 0U;
    if (max_depth > cap_depth) max_depth = cap_depth;
  }

  uint32_t *buf = jit_acquire_buf();
  if (!buf) return -1;

  uint32_t bc_to_a64[JIT_MAX_BC];
  jit_patch_t patches[JIT_MAX_BC];
  uint32_t patch_count = 0;

  jit_emit_t e = { buf, 0, 0 };
  jit_begin_write();

  /* Top-level prologue:
   * x19 = fr (regs), x20 = rem_depth (max_depth), x21 = fault_pc,
   * x22 = regs + reg_cap, x23 = regs_root, x24 = entry_sp, x25 = max_depth. */
  emit32(&e, 0xA9BF7BFDU); /* STP x29, x30, [sp, #-16]! */
  emit32(&e, 0xA9BF53F3U); /* STP x19, x20, [sp, #-16]! */
  emit32(&e, 0xA9BF5BF5U); /* STP x21, x22, [sp, #-16]! */
  emit32(&e, 0xA9BF63F7U); /* STP x23, x24, [sp, #-16]! */
  emit32(&e, 0xA9BF6BF9U); /* STP x25, x26, [sp, #-16]! */
  emit32(&e, 0xAA0003F3U); /* MOV x19, x0 */
  emit32(&e, 0x2A0203F4U); /* MOV w20, w2 */
  emit32(&e, 0xAA0303F5U); /* MOV x21, x3 */
  emit32(&e, 0x8B214C16U); /* ADD x22, x0, w1, UXTW #3 */
  emit32(&e, 0xAA0003F7U); /* MOV x23, x0 */
  emit32(&e, 0x910003F8U); /* MOV x24, sp */
  emit32(&e, 0xAA1403F9U); /* MOV x25, x20 */

  uint32_t pc = 0;
  while (pc < bc_len && !e.oom) {
    bc_to_a64[pc] = e.len;
    uint64_t insn = code[pc];
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1  = PUDU_DECODE_SRC1(insn);
    uint16_t s2  = PUDU_DECODE_SRC2(insn);

    switch (op) {
      case PUDU_OP_HALT:
        emit32(&e, a64_movz(0, PUDU_VM_OK, 0));
        emit_call_epilogue(&e);
        pc++;
        break;
      case PUDU_OP_LOAD_IMM:
        emit_mov_imm64(&e, 9, code[pc + 1]);
        emit32(&e, a64_str_x19(9, dst));
        pc += 2;
        break;
      case PUDU_OP_MOV:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_str_x19(9, dst));
        pc++;
        break;
      case PUDU_OP_ADD:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_adds(11, 9, 10));
        JIT_SKIP_IF(7 /* VC */, { emit_call_fault_ret(&e, pc, PUDU_VM_OVERFLOW_ADD); });
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_SUB:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_subs(11, 9, 10));
        JIT_SKIP_IF(7 /* VC */, { emit_call_fault_ret(&e, pc, PUDU_VM_OVERFLOW_SUB); });
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_MUL:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_mul(11, 9, 10));
        emit32(&e, a64_smulh(12, 9, 10));
        emit32(&e, a64_cmp_asr63(12, 11));
        JIT_SKIP_IF(0 /* EQ */, { emit_call_fault_ret(&e, pc, PUDU_VM_OVERFLOW_MUL); });
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_DIV:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        JIT_SKIP_CBNZ(10, { emit_call_fault_ret(&e, pc, PUDU_VM_DIV_ZERO); });
        emit32(&e, 0xB100055FU); /* CMN x10, #1 */
        JIT_SKIP_IF(1 /* NE */, {
          emit_mov_imm64(&e, 12, 0x8000000000000000ULL);
          emit32(&e, a64_cmp(9, 12));
          JIT_SKIP_IF(1 /* NE */, { emit_call_fault_ret(&e, pc, PUDU_VM_OVERFLOW_DIV); });
        });
        emit32(&e, a64_sdiv(11, 9, 10));
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_REM: {
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        JIT_SKIP_CBNZ(10, { emit_call_fault_ret(&e, pc, PUDU_VM_DIV_ZERO); });
        emit32(&e, 0xB100055FU); /* CMN x10, #1 */
        uint32_t br_ne = e.len; emit32(&e, 0);
        emit32(&e, a64_movz(11, 0, 0));
        uint32_t br_done = e.len; emit32(&e, 0);
        e.buf[br_ne] = a64_b_cond(1 /* NE */, (int32_t)(e.len - br_ne));
        emit32(&e, a64_sdiv(12, 9, 10));
        emit32(&e, a64_msub(11, 12, 10, 9));
        e.buf[br_done] = a64_b((int32_t)(e.len - br_done));
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      }
      case PUDU_OP_NEG:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_subs(11, 31, 9));
        JIT_SKIP_IF(7 /* VC */, { emit_call_fault_ret(&e, pc, PUDU_VM_OVERFLOW_NEG); });
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_CMP_LT:
      case PUDU_OP_CMP_LE:
      case PUDU_OP_CMP_GT:
      case PUDU_OP_CMP_GE:
      case PUDU_OP_CMP_EQ:
      case PUDU_OP_CMP_NE: {
        static const uint8_t conds[6] = { 0xB, 0xD, 0xC, 0xA, 0x0, 0x1 };
        uint8_t cond = conds[op - PUDU_OP_CMP_LT];
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_cmp(9, 10));
        if (pc + 1 < bc_len && !is_target[pc + 1]) {
          uint64_t nw = code[pc + 1];
          uint8_t nop = PUDU_DECODE_OP(nw);
          if ((nop == PUDU_OP_JZ || nop == PUDU_OP_JNZ) && PUDU_DECODE_SRC1(nw) == dst) {
            uint8_t bcond = (nop == PUDU_OP_JZ) ? (uint8_t)(cond ^ 1U) : cond;
            patches[patch_count++] = (jit_patch_t){ e.len, PUDU_DECODE_SRC2(nw), 4, bcond };
            emit32(&e, 0);
            pc += 2;
            break;
          }
        }
        emit32(&e, a64_cset(11, cond));
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      }
      case PUDU_OP_NOT:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_cmp(9, 31));
        emit32(&e, a64_cset(11, 0x0));
        emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_JZ:
        emit32(&e, a64_ldr_x19(9, s1));
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 1, 9 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_JNZ:
        emit32(&e, a64_ldr_x19(9, s1));
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 2, 9 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_JMP:
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 0, 0 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_BIT_AND:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_and(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_BIT_OR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_orr(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_BIT_XOR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_eor(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_BIT_NOT:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_mvn(11, 9)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_SHL:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_lslv(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_SHR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_asrv(11, 9, 10)); emit32(&e, a64_str_x19(11, dst));
        pc++;
        break;
      case PUDU_OP_CALL: {
        uint16_t stride_bytes = (uint16_t)(s1 * 8U);
        JIT_SKIP_CBNZ(20, { emit_call_fault_ret(&e, pc, PUDU_VM_STACK_OVERFLOW); });
        emit32(&e, a64_sub_imm(20, 20, 1));
        emit32(&e, a64_add_imm(19, 19, stride_bytes));
        emit32(&e, 0xA9BF7BFDU); /* STP x29, x30, [sp, #-16]! */
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 3, 0 };
        emit32(&e, 0);
        emit32(&e, 0xA8C17BFDU); /* LDP x29, x30, [sp], #16 */
        emit32(&e, a64_sub_imm(19, 19, stride_bytes));
        emit32(&e, a64_add_imm(20, 20, 1));
        emit32(&e, a64_str_x19(0, dst));
        pc++;
        break;
      }
      case PUDU_OP_RET:
        emit32(&e, a64_ldr_x19(0, s1));
        emit32(&e, a64_cmp(20, 25));
        JIT_SKIP_IF(1 /* NE */, {
          emit32(&e, 0xF90002E0U); /* STR x0, [x23] */
          emit32(&e, a64_movz(0, PUDU_VM_OK, 0));
          emit_call_epilogue(&e);
        });
        emit32(&e, 0xD65F03C0U); /* RET */
        pc++;
        break;
      default:
        e.oom = 1;
        break;
    }
  }

  if (e.oom) {
    jit_end_write(buf, 4);
    return -1;
  }

  for (uint32_t i = 0; i < patch_count; i++) {
    uint32_t from = patches[i].insn_idx;
    uint32_t tbc = patches[i].target_bc;
    if (tbc >= bc_len) { jit_end_write(buf, 4); return -1; }
    int32_t delta = (int32_t)bc_to_a64[tbc] - (int32_t)from;
    if (patches[i].kind == 0) buf[from] = a64_b(delta);
    else if (patches[i].kind == 1) buf[from] = a64_cbz(patches[i].reg, delta);
    else if (patches[i].kind == 2) buf[from] = a64_cbnz(patches[i].reg, delta);
    else if (patches[i].kind == 4) buf[from] = a64_b_cond(patches[i].reg, delta);
    else if (patches[i].kind == 3) buf[from] = a64_bl(delta);
  }

  jit_end_write(buf, (size_t)e.len * 4U);

  pudu_jit_call_fn fn = (pudu_jit_call_fn)(void *)buf;
  return fn(regs, reg_cap, max_depth, fault_pc);
}

#else

int32_t pudu_vm_jit_exec(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    int32_t * restrict fault_pc)
{
  (void)code; (void)regs; (void)limit; (void)fault_pc;
  return -1;
}

int32_t pudu_vm_jit_exec_call(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    int32_t * restrict fault_pc)
{
  (void)code; (void)regs; (void)reg_cap; (void)max_depth; (void)fault_pc;
  return -1;
}

#endif
