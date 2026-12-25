/*
 * Layer 2: pudu_vm_jit_x64.h — Zero-dependency direct x86_64 native machine-code
 * Tier-2 JIT compiler for unboxed int64_t Layer 0 Pudu VM loops (System V AMD64 ABI).
 *
 * Calling convention:
 *   rdi = int64_t *regs
 *   rsi = int64_t  limit
 *   rdx = int32_t *fault_pc
 *
 * Callee-saved register assignment:
 *   rbx = regs base pointer
 *   r12 = limit
 *   r13 = fault_pc pointer
 *   r14 = loop iteration counter
 *   rax, rcx, rdx, r8, r9 = scratch
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#ifndef PUDU_VM_JIT_X64_H
#define PUDU_VM_JIT_X64_H

#if defined(__x86_64__) && (defined(__APPLE__) || defined(__linux__))

#include "pudu_vm_isa.h"
#include "pudu_vm_value.h"
#include <stdlib.h>
#include <string.h>
#include <sys/mman.h>

#define X64_CACHE_SLOTS  64U
#define X64_CACHE_MASK   (X64_CACHE_SLOTS - 1U)
#define X64_SLOT_BYTES   16384U
#define X64_ARENA_BYTES  (X64_CACHE_SLOTS * X64_SLOT_BYTES)
#define X64_MAX_BC       512U

typedef struct {
  uint64_t hash;
  uint32_t bc_len;
  uint32_t mode;
  uint64_t bc_copy[X64_MAX_BC];
} x64_cache_meta_t;

typedef struct {
  uint8_t *arena;
  x64_cache_meta_t meta[X64_CACHE_SLOTS];
} x64_tls_cache_t;

static _Thread_local x64_tls_cache_t tls_x64_cache;

typedef struct {
  uint8_t *buf;
  uint32_t len;
  int      oom;
} x64_emit_t;

typedef struct {
  uint32_t disp_off;
  uint32_t target_bc;
} x64_patch_t;

/* A failed compile has already overwritten the slot's code, so the slot no
   longer belongs to the region its metadata names; hash 0 never matches. */
static inline int32_t x64_abandon(x64_cache_meta_t *meta) {
  meta->hash = 0;
  meta->bc_len = 0;
  return -1;
}

static inline void x64_u8(x64_emit_t *e, uint8_t b) {
  if (PUDU_UNLIKELY(e->len >= X64_SLOT_BYTES)) { e->oom = 1; return; }
  e->buf[e->len++] = b;
}

static inline void x64_u32(x64_emit_t *e, uint32_t v) {
  if (PUDU_UNLIKELY(e->len + 4U > X64_SLOT_BYTES)) { e->oom = 1; return; }
  memcpy(e->buf + e->len, &v, 4);
  e->len += 4U;
}

static inline void x64_u64(x64_emit_t *e, uint64_t v) {
  if (PUDU_UNLIKELY(e->len + 8U > X64_SLOT_BYTES)) { e->oom = 1; return; }
  memcpy(e->buf + e->len, &v, 8);
  e->len += 8U;
}

/* Load [rbx + vreg*8] into rax (reg=0) or rcx (reg=1) or r8 (reg=8). */
static void x64_load_vreg(x64_emit_t *e, uint8_t dst, uint16_t vreg) {
  uint32_t disp = (uint32_t)vreg * 8U;
  uint8_t rex = 0x48U | ((dst >= 8U) ? 0x04U : 0U);
  x64_u8(e, rex);
  x64_u8(e, 0x8BU);
  x64_u8(e, (uint8_t)(0x83U | ((dst & 7U) << 3)));
  x64_u32(e, disp);
}

/* Store rax (src=0) or rdx (src=2) into [rbx + vreg*8]. */
static void x64_store_vreg(x64_emit_t *e, uint16_t vreg, uint8_t src) {
  uint32_t disp = (uint32_t)vreg * 8U;
  uint8_t rex = 0x48U | ((src >= 8U) ? 0x04U : 0U);
  x64_u8(e, rex);
  x64_u8(e, 0x89U);
  x64_u8(e, (uint8_t)(0x83U | ((src & 7U) << 3)));
  x64_u32(e, disp);
}

static void x64_epilogue(x64_emit_t *e) {
  x64_u8(e, 0x41U); x64_u8(e, 0x5EU); /* pop r14 */
  x64_u8(e, 0x41U); x64_u8(e, 0x5DU); /* pop r13 */
  x64_u8(e, 0x41U); x64_u8(e, 0x5CU); /* pop r12 */
  x64_u8(e, 0x5BU);                   /* pop rbx */
  x64_u8(e, 0xC3U);                   /* ret */
}

static void x64_fault_ret(x64_emit_t *e, uint32_t bc_pc, uint32_t fault_code) {
  /* mov dword ptr [r13], bc_pc */
  x64_u8(e, 0x41U); x64_u8(e, 0xC7U); x64_u8(e, 0x45U); x64_u8(e, 0x00U);
  x64_u32(e, bc_pc);
  /* mov eax, fault_code */
  x64_u8(e, 0xB8U); x64_u32(e, fault_code);
  x64_epilogue(e);
}

static uint64_t x64_hash_bc(const uint64_t *code, uint32_t len, uint32_t mode) {
  uint64_t h = 14695981039346656037ULL ^ ((uint64_t)mode * 0x9E3779B97F4A7C15ULL);
  for (uint32_t i = 0; i < len; i++) {
    h ^= code[i];
    h *= 1099511628211ULL;
  }
  return h ? h : 1ULL;
}

static uint8_t *x64_acquire_arena(void) {
  if (PUDU_LIKELY(tls_x64_cache.arena != NULL)) return tls_x64_cache.arena;
  void *mem = mmap(NULL, X64_ARENA_BYTES, PROT_READ | PROT_WRITE | PROT_EXEC,
                   MAP_PRIVATE | MAP_ANON, -1, 0);
  if (mem == MAP_FAILED) return NULL;
  tls_x64_cache.arena = (uint8_t *)mem;
  return tls_x64_cache.arena;
}

typedef int32_t (*pudu_x64_loop_fn)(int64_t *regs, int64_t bound, int32_t *fault_pc);

static int32_t pudu_vm_jit_exec_x64(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  uint32_t bc_len = 0;
  while (bc_len < X64_MAX_BC) {
    uint64_t w = code[bc_len++];
    uint8_t op = PUDU_DECODE_OP(w);
    if (op == PUDU_OP_HALT) break;
    if (op == PUDU_OP_LOAD_IMM) { bc_len++; continue; }
    if (op > PUDU_OP_SHR) return -1;
  }
  if (bc_len == 0 || bc_len >= X64_MAX_BC) return -1;

  uint8_t *arena = x64_acquire_arena();
  if (!arena) return -1;

  uint32_t bound_mode = pudu_vm_bound_mode(limit, running);
  uint32_t mode = bound_mode;
  uint64_t hash = x64_hash_bc(code, bc_len, mode);
  uint32_t slot_idx = (uint32_t)(hash & X64_CACHE_MASK);
  x64_cache_meta_t *meta = &tls_x64_cache.meta[slot_idx];
  uint8_t *buf = arena + (size_t)slot_idx * X64_SLOT_BYTES;

  if (PUDU_LIKELY(meta->hash == hash && meta->bc_len == bc_len && meta->mode == mode
      && memcmp(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t)) == 0)) {
    pudu_x64_loop_fn fn = (pudu_x64_loop_fn)(void *)buf;
    return fn(regs, pudu_vm_bound_word(limit, running), fault_pc);
  }

  uint32_t bc_to_off[X64_MAX_BC];
  x64_patch_t patches[X64_MAX_BC];
  uint32_t patch_count = 0;

  x64_emit_t e = { buf, 0, 0 };
  /* Prologue: push rbx, r12, r13, r14; move args into callee-saved regs. */
  x64_u8(&e, 0x53U);                   /* push rbx */
  x64_u8(&e, 0x41U); x64_u8(&e, 0x54U);/* push r12 */
  x64_u8(&e, 0x41U); x64_u8(&e, 0x55U);/* push r13 */
  x64_u8(&e, 0x41U); x64_u8(&e, 0x56U);/* push r14 */
  x64_u8(&e, 0x48U); x64_u8(&e, 0x89U); x64_u8(&e, 0xFBU); /* mov rbx, rdi */
  x64_u8(&e, 0x49U); x64_u8(&e, 0x89U); x64_u8(&e, 0xF4U); /* mov r12, rsi */
  x64_u8(&e, 0x49U); x64_u8(&e, 0x89U); x64_u8(&e, 0xD5U); /* mov r13, rdx */
  x64_u8(&e, 0x4DU); x64_u8(&e, 0x31U); x64_u8(&e, 0xF6U); /* xor r14, r14 */

  uint32_t pc = 0;
  while (pc < bc_len && !e.oom) {
    bc_to_off[pc] = e.len;
    uint64_t insn = code[pc];
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1  = PUDU_DECODE_SRC1(insn);
    uint16_t s2  = PUDU_DECODE_SRC2(insn);

    switch (op) {
      case PUDU_OP_HALT:
        x64_u8(&e, 0x31U); x64_u8(&e, 0xC0U); /* xor eax, eax */
        x64_epilogue(&e);
        pc++;
        break;
      case PUDU_OP_LOAD_IMM:
        x64_u8(&e, 0x48U); x64_u8(&e, 0xB8U); x64_u64(&e, code[pc + 1]); /* movabs rax, imm64 */
        x64_store_vreg(&e, dst, 0);
        pc += 2;
        break;
      case PUDU_OP_MOV:
        x64_load_vreg(&e, 0, s1);
        x64_store_vreg(&e, dst, 0);
        pc++;
        break;
      case PUDU_OP_ADD: {
        x64_load_vreg(&e, 0, s1);
        x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x01U); x64_u8(&e, 0xC8U); /* add rax, rcx */
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x81U); /* jno rel32 */
        uint32_t jno = e.len; x64_u32(&e, 0);
        x64_fault_ret(&e, pc, PUDU_VM_OVERFLOW_ADD);
        uint32_t rel = e.len - (jno + 4U); memcpy(e.buf + jno, &rel, 4);
        x64_store_vreg(&e, dst, 0);
        pc++;
        break;
      }
      case PUDU_OP_SUB: {
        x64_load_vreg(&e, 0, s1);
        x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x29U); x64_u8(&e, 0xC8U); /* sub rax, rcx */
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x81U); /* jno rel32 */
        uint32_t jno = e.len; x64_u32(&e, 0);
        x64_fault_ret(&e, pc, PUDU_VM_OVERFLOW_SUB);
        uint32_t rel = e.len - (jno + 4U); memcpy(e.buf + jno, &rel, 4);
        x64_store_vreg(&e, dst, 0);
        pc++;
        break;
      }
      case PUDU_OP_MUL: {
        x64_load_vreg(&e, 0, s1);
        x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x0FU); x64_u8(&e, 0xAFU); x64_u8(&e, 0xC1U); /* imul rax, rcx */
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x81U); /* jno rel32 */
        uint32_t jno = e.len; x64_u32(&e, 0);
        x64_fault_ret(&e, pc, PUDU_VM_OVERFLOW_MUL);
        uint32_t rel = e.len - (jno + 4U); memcpy(e.buf + jno, &rel, 4);
        x64_store_vreg(&e, dst, 0);
        pc++;
        break;
      }
      case PUDU_OP_DIV:
      case PUDU_OP_REM: {
        x64_load_vreg(&e, 0, s1);
        x64_load_vreg(&e, 1, s2);
        /* test rcx, rcx; jnz ok0 */
        x64_u8(&e, 0x48U); x64_u8(&e, 0x85U); x64_u8(&e, 0xC9U);
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x85U);
        uint32_t jnz0 = e.len; x64_u32(&e, 0);
        x64_fault_ret(&e, pc, PUDU_VM_DIV_ZERO);
        uint32_t r0 = e.len - (jnz0 + 4U); memcpy(e.buf + jnz0, &r0, 4);
        /* cmp rcx, -1; jne do_div */
        x64_u8(&e, 0x48U); x64_u8(&e, 0x83U); x64_u8(&e, 0xF9U); x64_u8(&e, 0xFFU);
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x85U);
        uint32_t jne_m1 = e.len; x64_u32(&e, 0);
        if (op == PUDU_OP_DIV) {
          /* movabs r8, INT64_MIN; cmp rax, r8; jne do_div; fault OVERFLOW_DIV */
          x64_u8(&e, 0x49U); x64_u8(&e, 0xB8U); x64_u64(&e, 0x8000000000000000ULL);
          x64_u8(&e, 0x4CU); x64_u8(&e, 0x39U); x64_u8(&e, 0xC0U);
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x85U);
          uint32_t jne_min = e.len; x64_u32(&e, 0);
          x64_fault_ret(&e, pc, PUDU_VM_OVERFLOW_DIV);
          uint32_t rmin = e.len - (jne_min + 4U); memcpy(e.buf + jne_min, &rmin, 4);
          uint32_t rm1 = e.len - (jne_m1 + 4U); memcpy(e.buf + jne_m1, &rm1, 4);
          x64_u8(&e, 0x48U); x64_u8(&e, 0x99U); /* cqo */
          x64_u8(&e, 0x48U); x64_u8(&e, 0xF7U); x64_u8(&e, 0xF9U); /* idiv rcx */
          x64_store_vreg(&e, dst, 0);
        } else {
          /* rem by -1 is always 0 */
          x64_u8(&e, 0x31U); x64_u8(&e, 0xD2U); /* xor edx, edx */
          x64_u8(&e, 0xE9U);
          uint32_t jmp_st = e.len; x64_u32(&e, 0);
          uint32_t rm1 = e.len - (jne_m1 + 4U); memcpy(e.buf + jne_m1, &rm1, 4);
          x64_u8(&e, 0x48U); x64_u8(&e, 0x99U); /* cqo */
          x64_u8(&e, 0x48U); x64_u8(&e, 0xF7U); x64_u8(&e, 0xF9U); /* idiv rcx */
          uint32_t rst = e.len - (jmp_st + 4U); memcpy(e.buf + jmp_st, &rst, 4);
          x64_store_vreg(&e, dst, 2);
        }
        pc++;
        break;
      }
      case PUDU_OP_NEG: {
        x64_load_vreg(&e, 0, s1);
        x64_u8(&e, 0x48U); x64_u8(&e, 0xF7U); x64_u8(&e, 0xD8U); /* neg rax */
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x81U); /* jno rel32 */
        uint32_t jno = e.len; x64_u32(&e, 0);
        x64_fault_ret(&e, pc, PUDU_VM_OVERFLOW_NEG);
        uint32_t rel = e.len - (jno + 4U); memcpy(e.buf + jno, &rel, 4);
        x64_store_vreg(&e, dst, 0);
        pc++;
        break;
      }
      case PUDU_OP_CMP_LT:
      case PUDU_OP_CMP_LE:
      case PUDU_OP_CMP_GT:
      case PUDU_OP_CMP_GE:
      case PUDU_OP_CMP_EQ:
      case PUDU_OP_CMP_NE: {
        static const uint8_t setcc[6] = { 0x9CU, 0x9EU, 0x9FU, 0x9DU, 0x94U, 0x95U };
        x64_load_vreg(&e, 0, s1);
        x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x39U); x64_u8(&e, 0xC8U); /* cmp rax, rcx */
        x64_u8(&e, 0x0FU); x64_u8(&e, setcc[op - PUDU_OP_CMP_LT]); x64_u8(&e, 0xC0U); /* setcc al */
        x64_u8(&e, 0x48U); x64_u8(&e, 0x0FU); x64_u8(&e, 0xB6U); x64_u8(&e, 0xC0U); /* movzx rax, al */
        x64_store_vreg(&e, dst, 0);
        pc++;
        break;
      }
      case PUDU_OP_NOT:
        x64_load_vreg(&e, 0, s1);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x85U); x64_u8(&e, 0xC0U); /* test rax, rax */
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x94U); x64_u8(&e, 0xC0U); /* sete al */
        x64_u8(&e, 0x48U); x64_u8(&e, 0x0FU); x64_u8(&e, 0xB6U); x64_u8(&e, 0xC0U); /* movzx rax, al */
        x64_store_vreg(&e, dst, 0);
        pc++;
        break;
      case PUDU_OP_JZ:
        x64_load_vreg(&e, 0, s1);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x85U); x64_u8(&e, 0xC0U); /* test rax, rax */
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x84U); /* je rel32 */
        patches[patch_count++] = (x64_patch_t){ e.len, s2 };
        x64_u32(&e, 0);
        pc++;
        break;
      case PUDU_OP_JNZ:
        x64_load_vreg(&e, 0, s1);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x85U); x64_u8(&e, 0xC0U); /* test rax, rax */
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x85U); /* jne rel32 */
        patches[patch_count++] = (x64_patch_t){ e.len, s2 };
        x64_u32(&e, 0);
        pc++;
        break;
      case PUDU_OP_JMP:
        x64_u8(&e, 0xE9U);
        patches[patch_count++] = (x64_patch_t){ e.len, s2 };
        x64_u32(&e, 0);
        pc++;
        break;
      case PUDU_OP_LOOP_BACK:
        if (bound_mode == PUDU_VM_WATCHED) {
          x64_u8(&e, 0x41U); x64_u8(&e, 0x83U); x64_u8(&e, 0x3CU); x64_u8(&e, 0x24U); x64_u8(&e, 0x00U); /* cmp dword [r12], 0 */
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x85U); /* jne on */
          uint32_t jne = e.len; x64_u32(&e, 0);
          x64_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT);
          uint32_t rel = e.len - (jne + 4U); memcpy(e.buf + jne, &rel, 4);
        } else if (bound_mode == PUDU_VM_COUNTED) {
          x64_u8(&e, 0x49U); x64_u8(&e, 0xFFU); x64_u8(&e, 0xC6U); /* inc r14 */
          x64_u8(&e, 0x4DU); x64_u8(&e, 0x39U); x64_u8(&e, 0xE6U); /* cmp r14, r12 */
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x8EU); /* jle ok */
          uint32_t jle = e.len; x64_u32(&e, 0);
          x64_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT);
          uint32_t rel = e.len - (jle + 4U); memcpy(e.buf + jle, &rel, 4);
        }
        x64_u8(&e, 0xE9U);
        patches[patch_count++] = (x64_patch_t){ e.len, s2 };
        x64_u32(&e, 0);
        pc++;
        break;
      case PUDU_OP_BIT_AND:
        x64_load_vreg(&e, 0, s1); x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x21U); x64_u8(&e, 0xC8U);
        x64_store_vreg(&e, dst, 0); pc++; break;
      case PUDU_OP_BIT_OR:
        x64_load_vreg(&e, 0, s1); x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x09U); x64_u8(&e, 0xC8U);
        x64_store_vreg(&e, dst, 0); pc++; break;
      case PUDU_OP_BIT_XOR:
        x64_load_vreg(&e, 0, s1); x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x31U); x64_u8(&e, 0xC8U);
        x64_store_vreg(&e, dst, 0); pc++; break;
      case PUDU_OP_BIT_NOT:
        x64_load_vreg(&e, 0, s1);
        x64_u8(&e, 0x48U); x64_u8(&e, 0xF7U); x64_u8(&e, 0xD0U);
        x64_store_vreg(&e, dst, 0); pc++; break;
      case PUDU_OP_SHL:
        x64_load_vreg(&e, 0, s1); x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0xD3U); x64_u8(&e, 0xE0U); /* shl rax, cl */
        x64_store_vreg(&e, dst, 0); pc++; break;
      case PUDU_OP_SHR:
        x64_load_vreg(&e, 0, s1); x64_load_vreg(&e, 1, s2);
        x64_u8(&e, 0x48U); x64_u8(&e, 0xD3U); x64_u8(&e, 0xF8U); /* sar rax, cl */
        x64_store_vreg(&e, dst, 0); pc++; break;
      default:
        e.oom = 1;
        break;
    }
  }

  if (e.oom) return x64_abandon(meta);

  for (uint32_t i = 0; i < patch_count; i++) {
    uint32_t off = patches[i].disp_off;
    uint32_t tbc = patches[i].target_bc;
    if (tbc >= bc_len) return x64_abandon(meta);
    int32_t rel = (int32_t)bc_to_off[tbc] - (int32_t)(off + 4U);
    memcpy(buf + off, &rel, 4);
  }

  meta->hash = hash;
  meta->bc_len = bc_len;
  meta->mode = mode;
  memcpy(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t));

  pudu_x64_loop_fn fn = (pudu_x64_loop_fn)(void *)buf;
  return fn(regs, pudu_vm_bound_word(limit, running), fault_pc);
}

/* Tagged 16-byte pudu_val_t helpers: kind at +0, payload (i64/f64) at +8. */
typedef int32_t (*pudu_x64_tagged_fn)(void *vals, int64_t bound, int32_t *fault_pc);

static void x64_load_tval_q(x64_emit_t *e, uint8_t dst, uint16_t vreg, uint32_t field_off) {
  uint32_t disp = (uint32_t)vreg * 16U + field_off;
  uint8_t rex = 0x48U | ((dst >= 8U) ? 0x04U : 0U);
  x64_u8(e, rex);
  x64_u8(e, 0x8BU);
  x64_u8(e, (uint8_t)(0x83U | ((dst & 7U) << 3)));
  x64_u32(e, disp);
}

static void x64_store_tval_q(x64_emit_t *e, uint16_t vreg, uint32_t field_off, uint8_t src) {
  uint32_t disp = (uint32_t)vreg * 16U + field_off;
  uint8_t rex = 0x48U | ((src >= 8U) ? 0x04U : 0U);
  x64_u8(e, rex);
  x64_u8(e, 0x89U);
  x64_u8(e, (uint8_t)(0x83U | ((src & 7U) << 3)));
  x64_u32(e, disp);
}

static void x64_store_tval_kind(x64_emit_t *e, uint16_t vreg, uint32_t kind) {
  uint32_t disp = (uint32_t)vreg * 16U;
  /* mov dword ptr [rbx + disp], kind; mov dword ptr [rbx + disp + 4], 0 */
  x64_u8(e, 0xC7U); x64_u8(e, 0x83U); x64_u32(e, disp); x64_u32(e, kind);
  x64_u8(e, 0xC7U); x64_u8(e, 0x83U); x64_u32(e, disp + 4U); x64_u32(e, 0U);
}

static void x64_load_tval_f(x64_emit_t *e, uint8_t xmm, uint16_t vreg) {
  uint32_t disp = (uint32_t)vreg * 16U + 8U;
  /* movsd xmm, qword ptr [rbx + disp] */
  x64_u8(e, 0xF2U); x64_u8(e, 0x0FU); x64_u8(e, 0x10U);
  x64_u8(e, (uint8_t)(0x83U | ((xmm & 7U) << 3)));
  x64_u32(e, disp);
}

static void x64_store_tval_f(x64_emit_t *e, uint16_t vreg, uint8_t xmm) {
  uint32_t disp = (uint32_t)vreg * 16U + 8U;
  x64_store_tval_kind(e, vreg, PUDU_VAL_FLOAT);
  /* movsd qword ptr [rbx + disp], xmm */
  x64_u8(e, 0xF2U); x64_u8(e, 0x0FU); x64_u8(e, 0x11U);
  x64_u8(e, (uint8_t)(0x83U | ((xmm & 7U) << 3)));
  x64_u32(e, disp);
}

static int32_t pudu_vm_jit_exec_tagged_x64(
    const uint64_t * restrict code,
    void * restrict vals,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  if (!code || !vals) return -1;

  uint32_t bc_len = 0;
  uint8_t is_float_reg[256];
  memset(is_float_reg, 0, sizeof(is_float_reg));

  while (bc_len < X64_MAX_BC) {
    uint64_t insn = code[bc_len];
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1 = PUDU_DECODE_SRC1(insn);
    uint16_t s2 = PUDU_DECODE_SRC2(insn);
    if (dst >= 256U || s1 >= 256U) return -1;
    switch (op) {
      case PUDU_OP_HALT:
        bc_len++;
        goto x64_tagged_scan_done;
      case PUDU_OP_LOAD_IMM:
        bc_len += 2U;
        break;
      case PUDU_OP_MOV:
      case PUDU_OP_ADD: case PUDU_OP_SUB: case PUDU_OP_MUL:
      case PUDU_OP_NEG:
      case PUDU_OP_CMP_LT: case PUDU_OP_CMP_LE: case PUDU_OP_CMP_EQ:
      case PUDU_OP_CMP_NE: case PUDU_OP_CMP_GT: case PUDU_OP_CMP_GE:
      case PUDU_OP_JMP: case PUDU_OP_JZ: case PUDU_OP_JNZ:
        bc_len++;
        break;
      case PUDU_OP_FADD: case PUDU_OP_FSUB: case PUDU_OP_FMUL: case PUDU_OP_FDIV:
      case PUDU_OP_FNEG: case PUDU_OP_FSQRT: case PUDU_OP_FABS:
        is_float_reg[dst] = 1;
        is_float_reg[s1] = 1;
        if (op != PUDU_OP_FNEG && op != PUDU_OP_FSQRT && op != PUDU_OP_FABS && s2 < 256U) {
          is_float_reg[s2] = 1;
        }
        bc_len++;
        break;
      case PUDU_OP_FCMP_LT: case PUDU_OP_FCMP_LE: case PUDU_OP_FCMP_EQ:
        is_float_reg[s1] = 1;
        if (s2 < 256U) is_float_reg[s2] = 1;
        bc_len++;
        break;
      default:
        return -1;
    }
  }
  return -1;

x64_tagged_scan_done:
  if (bc_len == 0U || bc_len > X64_MAX_BC) return -1;
  if (!x64_acquire_arena()) return -1;

  uint32_t mode = 2U;
  uint64_t hash = x64_hash_bc(code, bc_len, mode);
  uint32_t slot = (uint32_t)(hash & X64_CACHE_MASK);
  x64_cache_meta_t *meta = &tls_x64_cache.meta[slot];
  uint8_t *buf = tls_x64_cache.arena + (size_t)slot * X64_SLOT_BYTES;

  if (meta->hash == hash && meta->bc_len == bc_len && meta->mode == mode &&
      memcmp(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t)) == 0) {
    pudu_x64_tagged_fn fn = (pudu_x64_tagged_fn)(void *)buf;
    return fn(vals, pudu_vm_bound_word(limit, running), fault_pc);
  }

  x64_emit_t e = { buf, 0, 0 };
  uint32_t bc_to_off[X64_MAX_BC + 1U];
  x64_patch_t patches[X64_MAX_BC];
  uint32_t patch_count = 0;

  /* Prologue: save rbx, r12, r13, r14; rbx=vals, r12=bound, r13=fault_pc, r14=0 */
  x64_u8(&e, 0x53U);
  x64_u8(&e, 0x41U); x64_u8(&e, 0x54U);
  x64_u8(&e, 0x41U); x64_u8(&e, 0x55U);
  x64_u8(&e, 0x41U); x64_u8(&e, 0x56U);
  x64_u8(&e, 0x48U); x64_u8(&e, 0x89U); x64_u8(&e, 0xFBU);
  x64_u8(&e, 0x49U); x64_u8(&e, 0x89U); x64_u8(&e, 0xF4U);
  x64_u8(&e, 0x49U); x64_u8(&e, 0x89U); x64_u8(&e, 0xD5U);
  x64_u8(&e, 0x4DU); x64_u8(&e, 0x31U); x64_u8(&e, 0xF6U);

  uint32_t pc = 0;
  while (pc < bc_len && !e.oom) {
    bc_to_off[pc] = e.len;
    uint64_t insn = code[pc];
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1 = PUDU_DECODE_SRC1(insn);
    uint16_t s2 = PUDU_DECODE_SRC2(insn);

    switch (op) {
      case PUDU_OP_HALT:
        x64_u8(&e, 0x31U); x64_u8(&e, 0xC0U);
        x64_epilogue(&e);
        pc++;
        break;
      case PUDU_OP_LOAD_IMM: {
        uint64_t imm = code[pc + 1U];
        x64_store_tval_kind(&e, dst, is_float_reg[dst] ? PUDU_VAL_FLOAT : PUDU_VAL_INT);
        x64_u8(&e, 0x48U); x64_u8(&e, 0xB8U); x64_u64(&e, imm);
        x64_store_tval_q(&e, dst, 8U, 0);
        pc += 2U;
        break;
      }
      case PUDU_OP_MOV:
        x64_load_tval_q(&e, 0, s1, 0U);
        x64_store_tval_q(&e, dst, 0U, 0);
        x64_load_tval_q(&e, 0, s1, 8U);
        x64_store_tval_q(&e, dst, 8U, 0);
        pc++;
        break;
      case PUDU_OP_ADD:
      case PUDU_OP_SUB:
      case PUDU_OP_MUL: {
        x64_load_tval_q(&e, 0, s1, 8U);
        x64_load_tval_q(&e, 1, s2, 8U);
        if (op == PUDU_OP_ADD) {
          x64_u8(&e, 0x48U); x64_u8(&e, 0x01U); x64_u8(&e, 0xC8U);
        } else if (op == PUDU_OP_SUB) {
          x64_u8(&e, 0x48U); x64_u8(&e, 0x29U); x64_u8(&e, 0xC8U);
        } else {
          x64_u8(&e, 0x48U); x64_u8(&e, 0x0FU); x64_u8(&e, 0xAFU); x64_u8(&e, 0xC1U);
        }
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x81U);
        uint32_t jno = e.len; x64_u32(&e, 0);
        uint32_t ovf_code = (op == PUDU_OP_ADD) ? PUDU_VM_OVERFLOW_ADD
                          : (op == PUDU_OP_SUB) ? PUDU_VM_OVERFLOW_SUB
                                                : PUDU_VM_OVERFLOW_MUL;
        x64_fault_ret(&e, pc, ovf_code);
        uint32_t rel = e.len - (jno + 4U); memcpy(e.buf + jno, &rel, 4);
        x64_store_tval_kind(&e, dst, PUDU_VAL_INT);
        x64_store_tval_q(&e, dst, 8U, 0);
        pc++;
        break;
      }
      case PUDU_OP_NEG: {
        x64_load_tval_q(&e, 0, s1, 8U);
        x64_u8(&e, 0x48U); x64_u8(&e, 0xF7U); x64_u8(&e, 0xD8U);
        x64_u8(&e, 0x0FU); x64_u8(&e, 0x81U);
        uint32_t jno = e.len; x64_u32(&e, 0);
        x64_fault_ret(&e, pc, PUDU_VM_OVERFLOW_NEG);
        uint32_t rel = e.len - (jno + 4U); memcpy(e.buf + jno, &rel, 4);
        x64_store_tval_kind(&e, dst, PUDU_VAL_INT);
        x64_store_tval_q(&e, dst, 8U, 0);
        pc++;
        break;
      }
      case PUDU_OP_CMP_LT: case PUDU_OP_CMP_LE: case PUDU_OP_CMP_EQ:
      case PUDU_OP_CMP_NE: case PUDU_OP_CMP_GT: case PUDU_OP_CMP_GE: {
        x64_load_tval_q(&e, 0, s1, 8U);
        x64_load_tval_q(&e, 1, s2, 8U);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x39U); x64_u8(&e, 0xC8U);
        uint8_t setcc = 0x9CU;
        if (op == PUDU_OP_CMP_LE) setcc = 0x9EU;
        else if (op == PUDU_OP_CMP_EQ) setcc = 0x94U;
        else if (op == PUDU_OP_CMP_NE) setcc = 0x95U;
        else if (op == PUDU_OP_CMP_GT) setcc = 0x9FU;
        else if (op == PUDU_OP_CMP_GE) setcc = 0x9DU;
        x64_u8(&e, 0x0FU); x64_u8(&e, setcc); x64_u8(&e, 0xC0U);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x0FU); x64_u8(&e, 0xB6U); x64_u8(&e, 0xC0U);
        x64_store_tval_kind(&e, dst, PUDU_VAL_BOOL);
        x64_store_tval_q(&e, dst, 8U, 0);
        pc++;
        break;
      }
      case PUDU_OP_JMP:
        if (s1 <= pc) {
          x64_u8(&e, 0x49U); x64_u8(&e, 0xFFU); x64_u8(&e, 0xC6U);
          x64_u8(&e, 0x4DU); x64_u8(&e, 0x39U); x64_u8(&e, 0xE6U);
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x8EU);
          uint32_t jle = e.len; x64_u32(&e, 0);
          x64_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT);
          uint32_t rel = e.len - (jle + 4U); memcpy(e.buf + jle, &rel, 4);
        }
        x64_u8(&e, 0xE9U);
        patches[patch_count++] = (x64_patch_t){ e.len, s1 };
        x64_u32(&e, 0);
        pc++;
        break;
      case PUDU_OP_JZ:
      case PUDU_OP_JNZ: {
        x64_load_tval_q(&e, 0, s1, 8U);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x85U); x64_u8(&e, 0xC0U);
        x64_u8(&e, 0x0FU); x64_u8(&e, op == PUDU_OP_JZ ? 0x85U : 0x84U);
        uint32_t skip = e.len; x64_u32(&e, 0);
        if (s2 <= pc) {
          x64_u8(&e, 0x49U); x64_u8(&e, 0xFFU); x64_u8(&e, 0xC6U);
          x64_u8(&e, 0x4DU); x64_u8(&e, 0x39U); x64_u8(&e, 0xE6U);
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x8EU);
          uint32_t jle = e.len; x64_u32(&e, 0);
          x64_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT);
          uint32_t rel = e.len - (jle + 4U); memcpy(e.buf + jle, &rel, 4);
        }
        x64_u8(&e, 0xE9U);
        patches[patch_count++] = (x64_patch_t){ e.len, s2 };
        x64_u32(&e, 0);
        uint32_t srel = e.len - (skip + 4U); memcpy(e.buf + skip, &srel, 4);
        pc++;
        break;
      }
      case PUDU_OP_FADD: case PUDU_OP_FSUB: case PUDU_OP_FMUL: case PUDU_OP_FDIV: {
        x64_load_tval_f(&e, 0, s1);
        x64_load_tval_f(&e, 1, s2);
        uint8_t fop = 0x58U;
        if (op == PUDU_OP_FSUB) fop = 0x5CU;
        else if (op == PUDU_OP_FMUL) fop = 0x59U;
        else if (op == PUDU_OP_FDIV) fop = 0x5EU;
        x64_u8(&e, 0xF2U); x64_u8(&e, 0x0FU); x64_u8(&e, fop); x64_u8(&e, 0xC1U);
        x64_store_tval_f(&e, dst, 0);
        pc++;
        break;
      }
      case PUDU_OP_FSQRT:
        x64_load_tval_f(&e, 0, s1);
        x64_u8(&e, 0xF2U); x64_u8(&e, 0x0FU); x64_u8(&e, 0x51U); x64_u8(&e, 0xC0U);
        x64_store_tval_f(&e, dst, 0);
        pc++;
        break;
      case PUDU_OP_FNEG:
        x64_load_tval_q(&e, 0, s1, 8U);
        x64_u8(&e, 0x48U); x64_u8(&e, 0xB9U); x64_u64(&e, 0x8000000000000000ULL);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x31U); x64_u8(&e, 0xC8U);
        x64_store_tval_kind(&e, dst, PUDU_VAL_FLOAT);
        x64_store_tval_q(&e, dst, 8U, 0);
        pc++;
        break;
      case PUDU_OP_FABS:
        x64_load_tval_q(&e, 0, s1, 8U);
        x64_u8(&e, 0x48U); x64_u8(&e, 0xB9U); x64_u64(&e, 0x7FFFFFFFFFFFFFFFULL);
        x64_u8(&e, 0x48U); x64_u8(&e, 0x21U); x64_u8(&e, 0xC8U);
        x64_store_tval_kind(&e, dst, PUDU_VAL_FLOAT);
        x64_store_tval_q(&e, dst, 8U, 0);
        pc++;
        break;
      case PUDU_OP_FCMP_LT: case PUDU_OP_FCMP_LE: case PUDU_OP_FCMP_EQ: {
        /* NaN-safe float comparisons using ucomisd xmm1, xmm0 (for LT/LE) or xmm0, xmm1 (EQ). */
        x64_load_tval_f(&e, 0, s1);
        x64_load_tval_f(&e, 1, s2);
        if (op == PUDU_OP_FCMP_LT) {
          /* s1 < s2 <=> ucomisd xmm1, xmm0 => seta al (CF=0 && ZF=0, false on NaN!) */
          x64_u8(&e, 0x66U); x64_u8(&e, 0x0FU); x64_u8(&e, 0x2EU); x64_u8(&e, 0xC8U);
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x97U); x64_u8(&e, 0xC0U);
        } else if (op == PUDU_OP_FCMP_LE) {
          /* s1 <= s2 <=> ucomisd xmm1, xmm0 => setae al (CF=0, false on NaN!) */
          x64_u8(&e, 0x66U); x64_u8(&e, 0x0FU); x64_u8(&e, 0x2EU); x64_u8(&e, 0xC8U);
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x93U); x64_u8(&e, 0xC0U);
        } else {
          /* s1 == s2 <=> ucomisd xmm0, xmm1 => sete al; setnp cl; and al, cl */
          x64_u8(&e, 0x66U); x64_u8(&e, 0x0FU); x64_u8(&e, 0x2EU); x64_u8(&e, 0xC1U);
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x94U); x64_u8(&e, 0xC0U);
          x64_u8(&e, 0x0FU); x64_u8(&e, 0x9BU); x64_u8(&e, 0xC1U);
          x64_u8(&e, 0x20U); x64_u8(&e, 0xC8U);
        }
        x64_u8(&e, 0x48U); x64_u8(&e, 0x0FU); x64_u8(&e, 0xB6U); x64_u8(&e, 0xC0U);
        x64_store_tval_kind(&e, dst, PUDU_VAL_BOOL);
        x64_store_tval_q(&e, dst, 8U, 0);
        pc++;
        break;
      }
      default:
        e.oom = 1;
        break;
    }
  }

  if (e.oom) return x64_abandon(meta);

  for (uint32_t i = 0; i < patch_count; i++) {
    uint32_t off = patches[i].disp_off;
    uint32_t tbc = patches[i].target_bc;
    if (tbc >= bc_len) return x64_abandon(meta);
    int32_t rel = (int32_t)bc_to_off[tbc] - (int32_t)(off + 4U);
    memcpy(buf + off, &rel, 4);
  }

  meta->hash = hash;
  meta->bc_len = bc_len;
  meta->mode = mode;
  memcpy(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t));

  pudu_x64_tagged_fn fn = (pudu_x64_tagged_fn)(void *)buf;
  return fn(vals, pudu_vm_bound_word(limit, running), fault_pc);
}

#endif
#endif /* PUDU_VM_JIT_X64_H */
