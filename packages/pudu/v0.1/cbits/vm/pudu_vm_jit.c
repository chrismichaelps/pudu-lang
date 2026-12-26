/*
 * Layer 2: pudu_vm_jit.c — Zero-dependency direct ARM64 native machine-code
 * Tier-2 JIT compiler for Layer 0 Pudu VM bytecode.
 *
 * Features:
 *   - Global thread-local content-hashed JIT code cache (avoids repeated
 *     W^X permission toggles, icache flushes, and code emission on hot paths).
 *   - Hardware register allocation for loop virtual registers v0..v15 mapped
 *     directly to AArch64 x0..x15 (zero memory loads/stores inside loops),
 *     strictly respecting Apple ABI (x18 untouched, x29 frame pointer intact).
 *   - 16-byte loop back-edge target alignment for L1 instruction fetch width.
 *   - Sound single-use CMP + JZ/JNZ fusion to native CMP + B.cond.
 *   - Pure self-recursive call JIT (`pudu_vm_jit_exec_call`) with hoisted
 *     register-window depth bounds and generation-stamped L1 memoization for
 *     1-arg and 2-arg pure functions.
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

#define JIT_CACHE_SLOTS  64U
#define JIT_CACHE_MASK   (JIT_CACHE_SLOTS - 1U)
#define JIT_SLOT_INSNS   4096U
#define JIT_SLOT_BYTES   (JIT_SLOT_INSNS * 4U)
#define JIT_ARENA_BYTES  (JIT_CACHE_SLOTS * JIT_SLOT_BYTES)
#define JIT_MAX_BC       1024U
#define JIT_MEMO_SLOTS   4096U

typedef struct {
  uint64_t gen;
  int64_t  k0;
  int64_t  k1;
  int64_t  val;
} jit_memo_slot_t;

typedef struct {
  uint64_t hash;
  uint32_t bc_len;
  uint32_t mode;   /* loops: the bound; tagged: 0x200 | bound; calls: 0x100 | arity | bound << 12 */
  uint32_t max_stride;
  uint64_t bc_copy[JIT_MAX_BC];
} jit_cache_meta_t;

typedef struct {
  uint32_t *arena;
  jit_cache_meta_t meta[JIT_CACHE_SLOTS];
} jit_tls_cache_t;

static _Thread_local jit_tls_cache_t tls_jit_cache;
static _Thread_local jit_memo_slot_t tls_jit_memo[JIT_MEMO_SLOTS];
static _Thread_local uint64_t tls_jit_memo_gen = 0;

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
  if (PUDU_UNLIKELY(e->len >= JIT_SLOT_INSNS)) { e->oom = 1; return; }
  e->buf[e->len++] = w;
}

static uint64_t jit_hash_bc(const uint64_t *code, uint32_t len, uint32_t mode) {
  uint64_t h = 14695981039346656037ULL ^ ((uint64_t)mode * 0x9E3779B97F4A7C15ULL);
  for (uint32_t i = 0; i < len; i++) {
    h ^= code[i];
    h *= 1099511628211ULL;
  }
  return h ? h : 1ULL;
}

static uint32_t *jit_acquire_arena(void) {
  if (PUDU_LIKELY(tls_jit_cache.arena != NULL)) return tls_jit_cache.arena;
  int flags = MAP_PRIVATE | MAP_ANON;
#if defined(MAP_JIT)
  flags |= MAP_JIT;
#endif
  void *mem = mmap(NULL, JIT_ARENA_BYTES, PROT_READ | PROT_WRITE | PROT_EXEC, flags, -1, 0);
  if (mem == MAP_FAILED) return NULL;
  tls_jit_cache.arena = (uint32_t *)mem;
  return tls_jit_cache.arena;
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

/* Sets a tagged region's mode apart from a loop's or a call's. */
#define JIT_TAGGED_MODE 0x200U

/* Where a region's generated code lives, found from its instructions alone. */
typedef struct {
  uint64_t hash;
  uint32_t bc_len;
  uint32_t mode;
  jit_cache_meta_t *meta;
  uint32_t *buf;
} jit_place_t;

/* Hashes of regions the generator does not take, so an entry goes straight to
   the dispatch loop. A hash shared by two regions costs speed, not an answer. */
#define JIT_REFUSED_SLOTS 64U
static _Thread_local uint64_t tls_jit_refused[JIT_REFUSED_SLOTS];

/* 0 when the region is too long for a slot or there is no memory for code. */
static int jit_place(const uint64_t *code, uint32_t mode, jit_place_t *at) {
  uint32_t len = 0;
  while (len < JIT_MAX_BC) {
    uint8_t op = PUDU_DECODE_OP(code[len++]);
    if (op == PUDU_OP_HALT) break;
    if (op == PUDU_OP_LOAD_IMM) len++;
  }
  if (len >= JIT_MAX_BC) return 0;
  uint32_t *arena = jit_acquire_arena();
  if (!arena) return 0;
  at->hash = jit_hash_bc(code, len, mode);
  at->bc_len = len;
  at->mode = mode;
  uint32_t slot = (uint32_t)(at->hash & JIT_CACHE_MASK);
  at->meta = &tls_jit_cache.meta[slot];
  at->buf = arena + (size_t)slot * JIT_SLOT_INSNS;
  return 1;
}

static inline int jit_holds(const jit_place_t *at, const uint64_t *code) {
  return at->meta->hash == at->hash && at->meta->bc_len == at->bc_len && at->meta->mode == at->mode
    && memcmp(at->meta->bc_copy, code, (size_t)at->bc_len * sizeof(uint64_t)) == 0;
}

/* A failed compile has already overwritten the slot's code, so the slot no
   longer belongs to the region its metadata names; hash 0 never matches. */
static int32_t jit_abandon(jit_cache_meta_t *meta, uint32_t *buf) {
  meta->hash = 0;
  meta->bc_len = 0;
  jit_end_write(buf, 4);
  return -1;
}

/* AArch64 (A64) 32-bit instruction encoders. */
static inline uint32_t a64_nop(void) { return 0xD503201FU; }
static inline uint32_t a64_ldr_x19(uint8_t rt, uint16_t reg) {
  return 0xF9400260U | (((uint32_t)(reg & 0xFFFU)) << 10) | (rt & 31U);
}
static inline uint32_t a64_str_x19(uint8_t rt, uint16_t reg) {
  return 0xF9000260U | (((uint32_t)(reg & 0xFFFU)) << 10) | (rt & 31U);
}
static inline uint32_t a64_mov_reg(uint8_t rd, uint8_t rm) {
  return 0xAA0003E0U | (((uint32_t)(rm & 31U)) << 16) | (rd & 31U);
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
static inline uint32_t a64_cmn_imm1(uint8_t rn) {
  return 0xB100041FU | (((uint32_t)(rn & 31U)) << 5);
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

/* Scalar double-precision (D-register) A64 encoders for tagged Float64 loops. */
static inline uint32_t a64_ldr_d_x19_t(uint8_t dt, uint16_t vreg) {
  uint32_t uimm = (uint32_t)vreg * 2U + 1U;
  return 0xFD400260U | ((uimm & 0xFFFU) << 10) | (dt & 31U);
}
static inline uint32_t a64_str_d_x19_t(uint8_t dt, uint16_t vreg) {
  uint32_t uimm = (uint32_t)vreg * 2U + 1U;
  return 0xFD000260U | ((uimm & 0xFFFU) << 10) | (dt & 31U);
}
static inline uint32_t a64_ldr_x_x19_t(uint8_t rt, uint16_t vreg) {
  uint32_t uimm = (uint32_t)vreg * 2U + 1U;
  return 0xF9400260U | ((uimm & 0xFFFU) << 10) | (rt & 31U);
}
static inline uint32_t a64_str_x_x19_t(uint8_t rt, uint16_t vreg) {
  uint32_t uimm = (uint32_t)vreg * 2U + 1U;
  return 0xF9000260U | ((uimm & 0xFFFU) << 10) | (rt & 31U);
}
static inline uint32_t a64_ldr_w_len_x19_t(uint8_t rt, uint16_t vreg) {
  uint32_t uimm = (uint32_t)vreg * 4U + 1U;
  return 0xB9400260U | ((uimm & 0xFFFU) << 10) | (rt & 31U);
}
static inline uint32_t a64_cmp_imm(uint8_t rn, uint16_t imm12) {
  return 0xF100001FU | (((uint32_t)(imm12 & 0xFFFU)) << 10) | (((uint32_t)(rn & 31U)) << 5);
}
/* SBFM/UBFM Xd, Xn, #0, #(bits-1): sign-extends or zero-extends the low bits. */
static inline uint32_t a64_extend_low(uint8_t rd, uint8_t rn, uint32_t bits, uint32_t is_signed) {
  uint32_t base = is_signed ? 0x93400000U : 0xD3400000U;
  return base | ((bits - 1U) << 10) | (((uint32_t)(rn & 31U)) << 5) | (rd & 31U);
}
static inline uint32_t a64_add_lsl4(uint8_t rd, uint8_t rn, uint8_t rm) {
  return 0x8B001000U | (((uint32_t)(rm & 31U)) << 16) | (((uint32_t)(rn & 31U)) << 5) | (rd & 31U);
}
static inline uint32_t a64_ldr_x_hdr_x19_t(uint8_t rt, uint16_t vreg) {
  uint32_t uimm = (uint32_t)vreg * 2U;
  return 0xF9400260U | ((uimm & 0xFFFU) << 10) | (rt & 31U);
}
static inline uint32_t a64_str_x_hdr_x19_t(uint8_t rt, uint16_t vreg) {
  uint32_t uimm = (uint32_t)vreg * 2U;
  return 0xF9000260U | ((uimm & 0xFFFU) << 10) | (rt & 31U);
}
static inline uint32_t a64_ldr_x_item_hdr(uint8_t rt, uint8_t rn, uint16_t idx) {
  uint32_t uimm = (uint32_t)idx * 2U;
  return 0xF9400000U | ((uimm & 0xFFFU) << 10) | (((uint32_t)(rn & 31U)) << 5) | (rt & 31U);
}
static inline uint32_t a64_str_x_item_hdr(uint8_t rt, uint8_t rn, uint16_t idx) {
  uint32_t uimm = (uint32_t)idx * 2U;
  return 0xF9000000U | ((uimm & 0xFFFU) << 10) | (((uint32_t)(rn & 31U)) << 5) | (rt & 31U);
}
static inline uint32_t a64_ldr_x_field(uint8_t rt, uint8_t rn, uint16_t idx) {
  uint32_t uimm = (uint32_t)idx * 2U + 1U;
  return 0xF9400000U | ((uimm & 0xFFFU) << 10) | (((uint32_t)(rn & 31U)) << 5) | (rt & 31U);
}
static inline uint32_t a64_str_x_field(uint8_t rt, uint8_t rn, uint16_t idx) {
  uint32_t uimm = (uint32_t)idx * 2U + 1U;
  return 0xF9000000U | ((uimm & 0xFFFU) << 10) | (((uint32_t)(rn & 31U)) << 5) | (rt & 31U);
}
static inline uint32_t a64_ldr_d_field(uint8_t dt, uint8_t rn, uint16_t idx) {
  uint32_t uimm = (uint32_t)idx * 2U + 1U;
  return 0xFD400000U | ((uimm & 0xFFFU) << 10) | (((uint32_t)(rn & 31U)) << 5) | (dt & 31U);
}
static inline uint32_t a64_str_d_field(uint8_t dt, uint8_t rn, uint16_t idx) {
  uint32_t uimm = (uint32_t)idx * 2U + 1U;
  return 0xFD000000U | ((uimm & 0xFFFU) << 10) | (((uint32_t)(rn & 31U)) << 5) | (dt & 31U);
}
static inline uint32_t a64_ldrb_index(uint8_t rt, uint8_t rn, uint8_t rm) {
  return 0x38606800U | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rt;
}
static inline uint32_t a64_fmov_d_x(uint8_t dd, uint8_t rn) {
  return 0x9E670000U | (((uint32_t)(rn & 31U)) << 5) | (dd & 31U);
}
static inline uint32_t a64_fadd(uint8_t dd, uint8_t dn, uint8_t dm) {
  return 0x1E602800U | ((uint32_t)dm << 16) | ((uint32_t)dn << 5) | dd;
}
static inline uint32_t a64_fsub(uint8_t dd, uint8_t dn, uint8_t dm) {
  return 0x1E603800U | ((uint32_t)dm << 16) | ((uint32_t)dn << 5) | dd;
}
static inline uint32_t a64_fmul(uint8_t dd, uint8_t dn, uint8_t dm) {
  return 0x1E600800U | ((uint32_t)dm << 16) | ((uint32_t)dn << 5) | dd;
}
static inline uint32_t a64_fdiv(uint8_t dd, uint8_t dn, uint8_t dm) {
  return 0x1E601800U | ((uint32_t)dm << 16) | ((uint32_t)dn << 5) | dd;
}
static inline uint32_t a64_fneg(uint8_t dd, uint8_t dn) {
  return 0x1E614000U | ((uint32_t)dn << 5) | dd;
}
static inline uint32_t a64_fabs(uint8_t dd, uint8_t dn) {
  return 0x1E60C000U | ((uint32_t)dn << 5) | dd;
}
static inline uint32_t a64_fsqrt(uint8_t dd, uint8_t dn) {
  return 0x1E61C000U | ((uint32_t)dn << 5) | dd;
}
static inline uint32_t a64_fmov(uint8_t dd, uint8_t dn) {
  return 0x1E604000U | ((uint32_t)dn << 5) | dd;
}
static inline uint32_t a64_fcmp(uint8_t dn, uint8_t dm) {
  return 0x1E602000U | ((uint32_t)dm << 16) | ((uint32_t)dn << 5);
}

static void emit_mov_imm64(jit_emit_t *e, uint8_t rd, uint64_t v) {
  emit32(e, a64_movz(rd, (uint16_t)(v & 0xFFFFU), 0));
  if ((v >> 16) & 0xFFFFU) emit32(e, a64_movk(rd, (uint16_t)((v >> 16) & 0xFFFFU), 1));
  if ((v >> 32) & 0xFFFFU) emit32(e, a64_movk(rd, (uint16_t)((v >> 32) & 0xFFFFU), 2));
  if ((v >> 48) & 0xFFFFU) emit32(e, a64_movk(rd, (uint16_t)((v >> 48) & 0xFFFFU), 3));
}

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

/* Loop JIT (`pudu_vm_jit_exec`) with hardware register allocation (v0..v15 -> x0..x15). */

static void emit_loop_epilogue(jit_emit_t *e) {
  emit32(e, 0xA8C173FBU); /* LDP x27, x28, [sp], #16 */
  emit32(e, 0xA8C15BF5U); /* LDP x21, x22, [sp], #16 */
  emit32(e, 0xA8C153F3U); /* LDP x19, x20, [sp], #16 */
  emit32(e, 0xA8C17BFDU); /* LDP x29, x30, [sp], #16 */
  emit32(e, 0xD65F03C0U); /* RET */
}

static void emit_loop_fault_ret(jit_emit_t *e, uint32_t bc_pc, uint32_t fault_code) {
  emit32(e, a64_movz(16, (uint16_t)(bc_pc & 0xFFFFU), 0));
  emit32(e, 0xB90002B0U); /* STR w16, [x21] */
  emit32(e, a64_movz(0, (uint16_t)fault_code, 0));
  emit_loop_epilogue(e);
}

static inline uint8_t load_vreg(jit_emit_t *e, uint16_t vreg, uint8_t scratch) {
  if (vreg < 16U) return (uint8_t)vreg;
  emit32(e, a64_ldr_x19(scratch, vreg));
  return scratch;
}

static inline uint8_t dst_vreg(uint16_t vreg, uint8_t scratch) {
  return (vreg < 16U) ? (uint8_t)vreg : scratch;
}

static inline void commit_vreg(jit_emit_t *e, uint16_t vreg, uint8_t hw) {
  if (vreg >= 16U) emit32(e, a64_str_x19(hw, vreg));
}

typedef int32_t (*pudu_jit_loop_fn)(int64_t *regs, int64_t bound, int32_t *fault_pc);

int32_t pudu_vm_jit_exec(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  uint8_t is_target[JIT_MAX_BC];
  uint8_t is_back_target[JIT_MAX_BC];
  uint16_t read_count[64];
  memset(is_target, 0, sizeof(is_target));
  memset(is_back_target, 0, sizeof(is_back_target));
  memset(read_count, 0, sizeof(read_count));

  uint32_t bc_len = 0;
  uint32_t written_mask = 0;
  uint32_t used_mask = 0;
  while (bc_len < JIT_MAX_BC) {
    uint64_t w = code[bc_len++];
    uint8_t op = PUDU_DECODE_OP(w);
    if (op == PUDU_OP_HALT) break;
    uint16_t d  = PUDU_DECODE_DST(w);
    uint16_t s1 = PUDU_DECODE_SRC1(w);
    uint16_t s2 = PUDU_DECODE_SRC2(w);
    if (op == PUDU_OP_LOAD_IMM) {
      bc_len++;
      if (d >= 4096U) return -1;
      if (d < 16U) { written_mask |= (1U << d); used_mask |= (1U << d); }
      continue;
    }
    if (op > PUDU_OP_SHR) return -1;
    if (d >= 4096U || s1 >= 4096U) return -1;
    if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ || op == PUDU_OP_JMP || op == PUDU_OP_LOOP_BACK) {
      if (s2 < JIT_MAX_BC) {
        is_target[s2] = 1;
        if (op == PUDU_OP_LOOP_BACK) is_back_target[s2] = 1;
      }
      if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ) {
        if (s1 < 16U) used_mask |= (1U << s1);
        if (s1 < 64U) read_count[s1]++;
      }
    } else {
      if (s2 >= 4096U) return -1;
      if (d < 16U)  { written_mask |= (1U << d); used_mask |= (1U << d); }
      if (s1 < 16U) used_mask |= (1U << s1);
      if (s1 < 64U) read_count[s1]++;
      if (op != PUDU_OP_MOV && op != PUDU_OP_NEG && op != PUDU_OP_NOT && op != PUDU_OP_BIT_NOT) {
        if (s2 < 16U) used_mask |= (1U << s2);
        if (s2 < 64U) read_count[s2]++;
      }
    }
  }
  if (bc_len == 0 || bc_len >= JIT_MAX_BC) return -1;

  uint32_t *arena = jit_acquire_arena();
  if (!arena) return -1;

  uint32_t bound_mode = pudu_vm_bound_mode(limit, running);
  uint32_t mode = bound_mode;
  uint64_t hash = jit_hash_bc(code, bc_len, mode);
  uint32_t slot_idx = (uint32_t)(hash & JIT_CACHE_MASK);
  jit_cache_meta_t *meta = &tls_jit_cache.meta[slot_idx];
  uint32_t *buf = arena + (size_t)slot_idx * JIT_SLOT_INSNS;

  if (PUDU_LIKELY(meta->hash == hash && meta->bc_len == bc_len && meta->mode == mode
      && memcmp(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t)) == 0)) {
    pudu_jit_loop_fn fn = (pudu_jit_loop_fn)(void *)buf;
    return fn(regs, pudu_vm_bound_word(limit, running), fault_pc);
  }

  uint32_t bc_to_a64[JIT_MAX_BC];
  jit_patch_t patches[JIT_MAX_BC];
  uint32_t patch_count = 0;

  jit_emit_t e = { buf, 0, 0 };
  jit_begin_write();

  /* Prologue: save x29,x30,x19..x22,x27,x28; x19=regs, x20=bound, x21=fault_pc, x22=0 */
  emit32(&e, 0xA9BF7BFDU); /* STP x29, x30, [sp, #-16]! */
  emit32(&e, 0xA9BF53F3U); /* STP x19, x20, [sp, #-16]! */
  emit32(&e, 0xA9BF5BF5U); /* STP x21, x22, [sp, #-16]! */
  emit32(&e, 0xA9BF73FBU); /* STP x27, x28, [sp, #-16]! */
  emit32(&e, 0xAA0003F3U); /* MOV x19, x0 */
  emit32(&e, 0xAA0103F4U); /* MOV x20, x1 */
  emit32(&e, 0xAA0203F5U); /* MOV x21, x2 */
  emit32(&e, 0xD2800016U); /* MOV x22, #0 */

  /* Preload used pinned virtual registers v0..v15 into hardware x0..x15. */
  for (uint16_t r = 0; r < 16U; r++) {
    if (used_mask & (1U << r)) emit32(&e, a64_ldr_x19((uint8_t)r, r));
  }

  uint32_t pc = 0;
  while (pc < bc_len && !e.oom) {
    if (is_back_target[pc]) {
      while ((e.len & 3U) != 0U) emit32(&e, a64_nop());
    }
    bc_to_a64[pc] = e.len;
    uint64_t insn = code[pc];
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1  = PUDU_DECODE_SRC1(insn);
    uint16_t s2  = PUDU_DECODE_SRC2(insn);

    switch (op) {
      case PUDU_OP_HALT:
        for (uint16_t r = 0; r < 16U; r++) {
          if (written_mask & (1U << r)) emit32(&e, a64_str_x19((uint8_t)r, r));
        }
        emit32(&e, a64_movz(0, PUDU_VM_OK, 0));
        emit_loop_epilogue(&e);
        pc++;
        break;
      case PUDU_OP_LOAD_IMM: {
        uint8_t rd = dst_vreg(dst, 16);
        emit_mov_imm64(&e, rd, code[pc + 1]);
        commit_vreg(&e, dst, rd);
        pc += 2;
        break;
      }
      case PUDU_OP_MOV: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t rd = dst_vreg(dst, 16);
        if (rd != r1) emit32(&e, a64_mov_reg(rd, r1));
        commit_vreg(&e, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_ADD: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t r2 = load_vreg(&e, s2, 17);
        uint8_t rd = dst_vreg(dst, 28);
        emit32(&e, a64_adds(rd, r1, r2));
        JIT_SKIP_IF(7 /* VC */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_ADD); });
        commit_vreg(&e, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_SUB: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t r2 = load_vreg(&e, s2, 17);
        uint8_t rd = dst_vreg(dst, 28);
        emit32(&e, a64_subs(rd, r1, r2));
        JIT_SKIP_IF(7 /* VC */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_SUB); });
        commit_vreg(&e, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_MUL: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t r2 = load_vreg(&e, s2, 17);
        emit32(&e, a64_mul(28, r1, r2));
        emit32(&e, a64_smulh(16, r1, r2));
        emit32(&e, a64_cmp_asr63(16, 28));
        JIT_SKIP_IF(0 /* EQ */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_MUL); });
        if (dst < 16U) emit32(&e, a64_mov_reg((uint8_t)dst, 28));
        else emit32(&e, a64_str_x19(28, dst));
        pc++;
        break;
      }
      case PUDU_OP_DIV: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t r2 = load_vreg(&e, s2, 17);
        uint8_t rd = dst_vreg(dst, 28);
        JIT_SKIP_CBNZ(r2, { emit_loop_fault_ret(&e, pc, PUDU_VM_DIV_ZERO); });
        emit32(&e, a64_cmn_imm1(r2));
        JIT_SKIP_IF(1 /* NE */, {
          emit_mov_imm64(&e, 28, 0x8000000000000000ULL);
          emit32(&e, a64_cmp(r1, 28));
          JIT_SKIP_IF(1 /* NE */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_DIV); });
        });
        emit32(&e, a64_sdiv(rd, r1, r2));
        commit_vreg(&e, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_REM: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t r2 = load_vreg(&e, s2, 17);
        uint8_t rd = dst_vreg(dst, 28);
        JIT_SKIP_CBNZ(r2, { emit_loop_fault_ret(&e, pc, PUDU_VM_DIV_ZERO); });
        emit32(&e, a64_cmn_imm1(r2));
        uint32_t br_ne = e.len; emit32(&e, 0);
        emit32(&e, a64_movz(rd, 0, 0));
        uint32_t br_done = e.len; emit32(&e, 0);
        e.buf[br_ne] = a64_b_cond(1 /* NE */, (int32_t)(e.len - br_ne));
        emit32(&e, a64_sdiv(28, r1, r2));
        emit32(&e, a64_msub(rd, 28, r2, r1));
        e.buf[br_done] = a64_b((int32_t)(e.len - br_done));
        commit_vreg(&e, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_NEG: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t rd = dst_vreg(dst, 28);
        emit32(&e, a64_subs(rd, 31, r1));
        JIT_SKIP_IF(7 /* VC */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_NEG); });
        commit_vreg(&e, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_CMP_LT:
      case PUDU_OP_CMP_LE:
      case PUDU_OP_CMP_GT:
      case PUDU_OP_CMP_GE:
      case PUDU_OP_CMP_EQ:
      case PUDU_OP_CMP_NE: {
        static const uint8_t conds[6] = { 0xB, 0xD, 0xC, 0xA, 0x0, 0x1 };
        uint8_t cond = conds[op - PUDU_OP_CMP_LT];
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t r2 = load_vreg(&e, s2, 17);
        emit32(&e, a64_cmp(r1, r2));
        if (pc + 1 < bc_len && !is_target[pc + 1] && dst < 64U && read_count[dst] == 1U) {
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
        uint8_t rd = dst_vreg(dst, 28);
        emit32(&e, a64_cset(rd, cond));
        commit_vreg(&e, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_NOT: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        uint8_t rd = dst_vreg(dst, 28);
        emit32(&e, a64_cmp(r1, 31));
        emit32(&e, a64_cset(rd, 0x0));
        commit_vreg(&e, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_JZ: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 1, r1 };
        emit32(&e, 0);
        pc++;
        break;
      }
      case PUDU_OP_JNZ: {
        uint8_t r1 = load_vreg(&e, s1, 16);
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 2, r1 };
        emit32(&e, 0);
        pc++;
        break;
      }
      case PUDU_OP_JMP:
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 0, 0 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_LOOP_BACK:
        if (bound_mode == PUDU_VM_COUNTED) {
          emit32(&e, a64_add_imm(22, 22, 1));
          emit32(&e, a64_cmp(22, 20));
          JIT_SKIP_IF(0xD /* LE */, { emit_loop_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT); });
        } else if (bound_mode == PUDU_VM_WATCHED) {
          emit32(&e, 0xB9400296U); /* LDR w22, [x20] */
          JIT_SKIP_CBNZ(22, { emit_loop_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT); });
        }
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 0, 0 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_BIT_AND: {
        uint8_t r1 = load_vreg(&e, s1, 16), r2 = load_vreg(&e, s2, 17), rd = dst_vreg(dst, 28);
        emit32(&e, a64_and(rd, r1, r2)); commit_vreg(&e, dst, rd); pc++; break;
      }
      case PUDU_OP_BIT_OR: {
        uint8_t r1 = load_vreg(&e, s1, 16), r2 = load_vreg(&e, s2, 17), rd = dst_vreg(dst, 28);
        emit32(&e, a64_orr(rd, r1, r2)); commit_vreg(&e, dst, rd); pc++; break;
      }
      case PUDU_OP_BIT_XOR: {
        uint8_t r1 = load_vreg(&e, s1, 16), r2 = load_vreg(&e, s2, 17), rd = dst_vreg(dst, 28);
        emit32(&e, a64_eor(rd, r1, r2)); commit_vreg(&e, dst, rd); pc++; break;
      }
      case PUDU_OP_BIT_NOT: {
        uint8_t r1 = load_vreg(&e, s1, 16), rd = dst_vreg(dst, 28);
        emit32(&e, a64_mvn(rd, r1)); commit_vreg(&e, dst, rd); pc++; break;
      }
      case PUDU_OP_SHL: {
        uint8_t r1 = load_vreg(&e, s1, 16), r2 = load_vreg(&e, s2, 17), rd = dst_vreg(dst, 28);
        emit32(&e, a64_lslv(rd, r1, r2)); commit_vreg(&e, dst, rd); pc++; break;
      }
      case PUDU_OP_SHR: {
        uint8_t r1 = load_vreg(&e, s1, 16), r2 = load_vreg(&e, s2, 17), rd = dst_vreg(dst, 28);
        emit32(&e, a64_asrv(rd, r1, r2)); commit_vreg(&e, dst, rd); pc++; break;
      }
      default:
        e.oom = 1;
        break;
    }
  }

  if (e.oom) return jit_abandon(meta, buf);

  for (uint32_t i = 0; i < patch_count; i++) {
    uint32_t from = patches[i].insn_idx;
    uint32_t tbc = patches[i].target_bc;
    if (tbc >= bc_len) return jit_abandon(meta, buf);
    int32_t delta = (int32_t)bc_to_a64[tbc] - (int32_t)from;
    if (patches[i].kind == 0) buf[from] = a64_b(delta);
    else if (patches[i].kind == 1) buf[from] = a64_cbz(patches[i].reg, delta);
    else if (patches[i].kind == 2) buf[from] = a64_cbnz(patches[i].reg, delta);
    else if (patches[i].kind == 4) buf[from] = a64_b_cond(patches[i].reg, delta);
  }

  jit_end_write(buf, (size_t)e.len * 4U);

  meta->hash = hash;
  meta->bc_len = bc_len;
  meta->mode = mode;
  memcpy(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t));

  pudu_jit_loop_fn fn = (pudu_jit_loop_fn)(void *)buf;
  return fn(regs, pudu_vm_bound_word(limit, running), fault_pc);
}

/* Recursive call JIT (`pudu_vm_jit_exec_call`) with generation-stamped L1 memoization. */

static void emit_call_epilogue(jit_emit_t *e) {
  emit32(e, 0x9100031FU); /* MOV sp, x24 */
  emit32(e, 0xA8C173FBU); /* LDP x27, x28, [sp], #16 */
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

/* Compute memo slot address into x12 (with k0 in x9, and k1 in x10 if arity==2). */
static void emit_memo_slot_addr(jit_emit_t *e, uint32_t arity) {
  emit32(e, a64_ldr_x19(9, 0));       /* x9 = fr[0] */
  emit32(e, a64_mul(11, 9, 28));      /* x11 = k0 * 0x9E3779B97F4A7C15 */
  if (arity == 2U) {
    emit32(e, a64_ldr_x19(10, 1));    /* x10 = fr[1] */
    emit_mov_imm64(e, 14, 0xBF58476D1CE4E5B9ULL);
    emit32(e, a64_mul(15, 10, 14));
    emit32(e, a64_eor(11, 11, 15));
  }
  emit32(e, 0xD374FD6BU);             /* LSR x11, x11, #52 (0..4095) */
  emit32(e, 0x8B0B174CU);             /* ADD x12, x26, x11, LSL #5 (32-byte slot) */
}

typedef int32_t (*pudu_jit_call_fn)(
    int64_t *regs, uint32_t reg_cap, uint32_t max_depth, int32_t *fault_pc,
    jit_memo_slot_t *memo, uint64_t gen, int64_t bound);

int32_t pudu_vm_jit_exec_call(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    uint32_t arity,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  uint8_t is_target[JIT_MAX_BC];
  uint16_t read_count[64];
  memset(is_target, 0, sizeof(is_target));
  memset(read_count, 0, sizeof(read_count));

  uint32_t bc_len = 0;
  uint32_t max_target = 0;
  uint32_t max_stride = 0;
  while (bc_len < JIT_MAX_BC) {
    uint32_t cur = bc_len++;
    uint64_t w = code[cur];
    uint8_t op = PUDU_DECODE_OP(w);
    uint16_t d  = PUDU_DECODE_DST(w);
    uint16_t s1 = PUDU_DECODE_SRC1(w);
    uint16_t s2 = PUDU_DECODE_SRC2(w);
    if (op == PUDU_OP_LOAD_IMM) {
      bc_len++;
      if (d >= 4096U) return -1;
      continue;
    }
    if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ || op == PUDU_OP_JMP || op == PUDU_OP_CALL) {
      if (s2 < JIT_MAX_BC) is_target[s2] = 1;
      if (s2 > max_target) max_target = s2;
      if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ) {
        if (s1 < 64U) read_count[s1]++;
      } else if (op == PUDU_OP_CALL) {
        if (s1 == 0 || s1 > 255U || d >= 4096U) return -1;
        if (s1 > max_stride) max_stride = s1;
      }
      continue;
    }
    if ((op == PUDU_OP_HALT || op == PUDU_OP_RET) && cur >= max_target) {
      if (op == PUDU_OP_RET && s1 < 64U) read_count[s1]++;
      break;
    }
    if (op > PUDU_OP_SHR && op != PUDU_OP_RET) return -1;
    if (d >= 4096U || s1 >= 4096U) return -1;
    if (s1 < 64U) read_count[s1]++;
    if (op != PUDU_OP_RET && op != PUDU_OP_MOV && op != PUDU_OP_NEG && op != PUDU_OP_NOT && op != PUDU_OP_BIT_NOT) {
      if (s2 >= 4096U) return -1;
      if (s2 < 64U) read_count[s2]++;
    }
  }
  if (bc_len == 0 || bc_len >= JIT_MAX_BC) return -1;

  if (max_stride > 0) {
    uint32_t cap_depth = (reg_cap / max_stride > 1U) ? (reg_cap / max_stride - 1U) : 0U;
    if (max_depth > cap_depth) max_depth = cap_depth;
  }

  uint32_t *arena = jit_acquire_arena();
  if (!arena) return -1;

  uint64_t gen = 0;
  if (arity == 1U || arity == 2U) {
    gen = ++tls_jit_memo_gen;
    if (PUDU_UNLIKELY(gen == 0)) {
      memset(tls_jit_memo, 0, sizeof(tls_jit_memo));
      gen = ++tls_jit_memo_gen;
    }
  }

  uint32_t bound_mode = pudu_vm_bound_mode(limit, running);
  uint32_t mode = 0x100U | (arity & 0xFFU) | (bound_mode << 12);
  uint64_t hash = jit_hash_bc(code, bc_len, mode);
  uint32_t slot_idx = (uint32_t)(hash & JIT_CACHE_MASK);
  jit_cache_meta_t *meta = &tls_jit_cache.meta[slot_idx];
  uint32_t *buf = arena + (size_t)slot_idx * JIT_SLOT_INSNS;

  if (PUDU_LIKELY(meta->hash == hash && meta->bc_len == bc_len && meta->mode == mode
      && memcmp(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t)) == 0)) {
    pudu_jit_call_fn fn = (pudu_jit_call_fn)(void *)buf;
    return fn(regs, reg_cap, max_depth, fault_pc, tls_jit_memo, gen, pudu_vm_bound_word(limit, running));
  }

  uint32_t bc_to_a64[JIT_MAX_BC];
  jit_patch_t patches[JIT_MAX_BC];
  uint32_t patch_count = 0;

  jit_emit_t e = { buf, 0, 0 };
  jit_begin_write();

  /* Top-level prologue:
   * x19=fr, x20=rem_depth, x21=fault_pc, x22=regs_end, x23=regs_root,
   * x24=entry_sp, x25=max_depth, x26=memo, x27=gen, x28=hash_mul, x6=bound. */
  emit32(&e, 0xA9BF7BFDU); /* STP x29, x30, [sp, #-16]! */
  emit32(&e, 0xA9BF53F3U); /* STP x19, x20, [sp, #-16]! */
  emit32(&e, 0xA9BF5BF5U); /* STP x21, x22, [sp, #-16]! */
  emit32(&e, 0xA9BF63F7U); /* STP x23, x24, [sp, #-16]! */
  emit32(&e, 0xA9BF6BF9U); /* STP x25, x26, [sp, #-16]! */
  emit32(&e, 0xA9BF73FBU); /* STP x27, x28, [sp, #-16]! */
  emit32(&e, 0xAA0003F3U); /* MOV x19, x0 */
  emit32(&e, 0x2A0203F4U); /* MOV w20, w2 */
  emit32(&e, 0xAA0303F5U); /* MOV x21, x3 */
  emit32(&e, 0x8B214C16U); /* ADD x22, x0, w1, UXTW #3 */
  emit32(&e, 0xAA0003F7U); /* MOV x23, x0 */
  emit32(&e, 0x910003F8U); /* MOV x24, sp */
  emit32(&e, 0xAA1403F9U); /* MOV x25, x20 */
  emit32(&e, 0xAA0403FAU); /* MOV x26, x4 */
  emit32(&e, 0xAA0503FBU); /* MOV x27, x5 */
  if (arity == 1U || arity == 2U) {
    emit_mov_imm64(&e, 28, 0x9E3779B97F4A7C15ULL);
  }

  uint32_t pc = 0;
  while (pc < bc_len && !e.oom) {
    if (pc == 0) {
      while ((e.len & 3U) != 0U) emit32(&e, a64_nop());
    }
    bc_to_a64[pc] = e.len;

    /* At function entry (pc == 0), probe L1 memo table for arity 1 or 2. */
    if (pc == 0 && (arity == 1U || arity == 2U)) {
      emit_memo_slot_addr(&e, arity);
      emit32(&e, 0xF940018DU); /* LDR x13, [x12, #0] (gen) */
      emit32(&e, a64_cmp(13, 27));
      JIT_SKIP_IF(1 /* NE */, {
        emit32(&e, 0xF940058DU); /* LDR x13, [x12, #8] (k0) */
        emit32(&e, a64_cmp(13, 9));
        JIT_SKIP_IF(1 /* NE */, {
          if (arity == 2U) {
            emit32(&e, 0xF940098DU); /* LDR x13, [x12, #16] (k1) */
            emit32(&e, a64_cmp(13, 10));
            JIT_SKIP_IF(1 /* NE */, {
              emit32(&e, 0xF9400D80U); /* LDR x0, [x12, #24] (val) */
              emit32(&e, a64_cmp(20, 25));
              JIT_SKIP_IF(1 /* NE */, {
                emit32(&e, 0xF90002E0U); /* STR x0, [x23] */
                emit32(&e, a64_movz(0, PUDU_VM_OK, 0));
                emit_call_epilogue(&e);
              });
              emit32(&e, 0xD65F03C0U); /* RET */
            });
          } else {
            emit32(&e, 0xF9400D80U); /* LDR x0, [x12, #24] (val) */
            emit32(&e, a64_cmp(20, 25));
            JIT_SKIP_IF(1 /* NE */, {
              emit32(&e, 0xF90002E0U); /* STR x0, [x23] */
              emit32(&e, a64_movz(0, PUDU_VM_OK, 0));
              emit_call_epilogue(&e);
            });
            emit32(&e, 0xD65F03C0U); /* RET */
          }
        });
      });
    }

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
        emit32(&e, a64_cmn_imm1(10));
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
        emit32(&e, a64_cmn_imm1(10));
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
        if (pc + 1 < bc_len && !is_target[pc + 1] && dst < 64U && read_count[dst] == 1U) {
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
        emit32(&e, a64_and(11, 9, 10)); emit32(&e, a64_str_x19(11, dst)); pc++; break;
      case PUDU_OP_BIT_OR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_orr(11, 9, 10)); emit32(&e, a64_str_x19(11, dst)); pc++; break;
      case PUDU_OP_BIT_XOR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_eor(11, 9, 10)); emit32(&e, a64_str_x19(11, dst)); pc++; break;
      case PUDU_OP_BIT_NOT:
        emit32(&e, a64_ldr_x19(9, s1));
        emit32(&e, a64_mvn(11, 9)); emit32(&e, a64_str_x19(11, dst)); pc++; break;
      case PUDU_OP_SHL:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_lslv(11, 9, 10)); emit32(&e, a64_str_x19(11, dst)); pc++; break;
      case PUDU_OP_SHR:
        emit32(&e, a64_ldr_x19(9, s1)); emit32(&e, a64_ldr_x19(10, s2));
        emit32(&e, a64_asrv(11, 9, 10)); emit32(&e, a64_str_x19(11, dst)); pc++; break;
      case PUDU_OP_CALL: {
        uint16_t stride_bytes = (uint16_t)(s1 * 8U);
        if (bound_mode == PUDU_VM_COUNTED) {
          JIT_SKIP_CBNZ(6, { emit_call_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT); });
          emit32(&e, a64_sub_imm(6, 6, 1));
        } else if (bound_mode == PUDU_VM_WATCHED) {
          emit32(&e, 0xB94000C7U); /* LDR w7, [x6] */
          JIT_SKIP_CBNZ(7, { emit_call_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT); });
        }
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
        if (arity == 1U || arity == 2U) {
          emit_memo_slot_addr(&e, arity);
          emit32(&e, 0xF900019BU); /* STR x27, [x12, #0]  (gen) */
          emit32(&e, 0xF9000589U); /* STR x9,  [x12, #8]  (k0) */
          if (arity == 2U) emit32(&e, 0xF900098AU); /* STR x10, [x12, #16] (k1) */
          emit32(&e, 0xF9000D80U); /* STR x0,  [x12, #24] (val) */
        }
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

  if (e.oom) return jit_abandon(meta, buf);

  for (uint32_t i = 0; i < patch_count; i++) {
    uint32_t from = patches[i].insn_idx;
    uint32_t tbc = patches[i].target_bc;
    if (tbc >= bc_len) return jit_abandon(meta, buf);
    int32_t delta = (int32_t)bc_to_a64[tbc] - (int32_t)from;
    if (patches[i].kind == 0) buf[from] = a64_b(delta);
    else if (patches[i].kind == 1) buf[from] = a64_cbz(patches[i].reg, delta);
    else if (patches[i].kind == 2) buf[from] = a64_cbnz(patches[i].reg, delta);
    else if (patches[i].kind == 3) buf[from] = a64_bl(delta);
    else if (patches[i].kind == 4) buf[from] = a64_b_cond(patches[i].reg, delta);
  }

  jit_end_write(buf, (size_t)e.len * 4U);

  meta->hash = hash;
  meta->bc_len = bc_len;
  meta->mode = mode;
  meta->max_stride = max_stride;
  memcpy(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t));

  pudu_jit_call_fn fn = (pudu_jit_call_fn)(void *)buf;
  return fn(regs, reg_cap, max_depth, fault_pc, tls_jit_memo, gen, pudu_vm_bound_word(limit, running));
}

/* Tagged Float64/Int/Bool/Aggregate loop JIT (`pudu_vm_jit_exec_tagged`) with
 * frequency-ranked 32-register hardware allocation: up to 16 hottest Int/Bool
 * regs -> x0..x15 and up to 16 hottest Float64 regs -> d0..d7,d16..d23. */
static inline uint8_t hw_dreg(uint16_t slot) {
  return (slot < 8U) ? (uint8_t)slot : (uint8_t)(slot + 8U);
}

static inline uint8_t load_x_t(jit_emit_t *e, const uint8_t *xmap, uint16_t vreg, uint8_t scratch) {
  if (vreg < 64U && xmap[vreg] != 0xFFU) return xmap[vreg];
  emit32(e, a64_ldr_x_x19_t(scratch, vreg));
  return scratch;
}

static inline uint8_t dst_x_t(const uint8_t *xmap, uint16_t vreg, uint8_t scratch) {
  return (vreg < 64U && xmap[vreg] != 0xFFU) ? xmap[vreg] : scratch;
}

static inline void commit_x_t(jit_emit_t *e, const uint8_t *xmap, uint16_t vreg, uint8_t hw) {
  if (vreg >= 64U || xmap[vreg] == 0xFFU) emit32(e, a64_str_x_x19_t(hw, vreg));
}

static inline uint8_t load_d_t(jit_emit_t *e, const uint8_t *dmap, uint16_t vreg, uint8_t scratch) {
  if (vreg < 64U && dmap[vreg] != 0xFFU) return hw_dreg(dmap[vreg]);
  emit32(e, a64_ldr_d_x19_t(scratch, vreg));
  return scratch;
}

static inline uint8_t dst_d_t(const uint8_t *dmap, uint16_t vreg, uint8_t scratch) {
  return (vreg < 64U && dmap[vreg] != 0xFFU) ? hw_dreg(dmap[vreg]) : scratch;
}

static inline void commit_d_t(jit_emit_t *e, const uint8_t *dmap, uint16_t vreg, uint8_t hw) {
  if (vreg >= 64U || dmap[vreg] == 0xFFU) emit32(e, a64_str_d_x19_t(hw, vreg));
}

/* Whole-slot copies, header and payload, between a register's slot and item
   `idx` of the block `base` points at. Both use x28. */
static inline void emit_slot_from_item(jit_emit_t *e, uint16_t vreg, uint8_t base, uint16_t idx) {
  emit32(e, a64_ldr_x_item_hdr(28, base, idx));
  emit32(e, a64_str_x_hdr_x19_t(28, vreg));
  emit32(e, a64_ldr_x_field(28, base, idx));
  emit32(e, a64_str_x_x19_t(28, vreg));
}

static inline void emit_item_from_slot(jit_emit_t *e, uint8_t base, uint16_t idx, uint16_t vreg) {
  emit32(e, a64_ldr_x_hdr_x19_t(28, vreg));
  emit32(e, a64_str_x_item_hdr(28, base, idx));
  emit32(e, a64_ldr_x_x19_t(28, vreg));
  emit32(e, a64_str_x_field(28, base, idx));
}

static void assign_hot_hw(uint64_t candidates, const uint16_t *weight, uint8_t *map_out) {
  memset(map_out, 0xFF, 64);
  for (uint8_t hw = 0; hw < 16U; hw++) {
    int best = -1;
    uint16_t best_w = 0;
    for (int v = 0; v < 64; v++) {
      if (!(candidates & (1ULL << v)) || map_out[v] != 0xFFU) continue;
      uint16_t w = weight[v] ? weight[v] : 1U;
      if (best < 0 || w > best_w) { best = v; best_w = w; }
    }
    if (best < 0) break;
    map_out[best] = hw;
  }
}

typedef int32_t (*pudu_jit_tagged_fn)(void *vals, int64_t bound, int32_t *fault_pc);

/* Analyses and generates a region the cache does not hold, then runs it.
   `at` is its slot; -1 when the generator does not take the region. */
static int32_t jit_generate_tagged(
    const jit_place_t *at,
    const uint64_t * restrict code,
    void * restrict vals,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  uint8_t is_target[JIT_MAX_BC];
  uint8_t is_back_target[JIT_MAX_BC];
  uint16_t read_count[64];
  memset(is_target, 0, sizeof(is_target));
  memset(is_back_target, 0, sizeof(is_back_target));
  memset(read_count, 0, sizeof(read_count));

  uint32_t bc_len = 0;
  uint64_t float_mask = 0;
  uint64_t int_mask = 0;
  uint64_t agg_mask = 0;
  uint64_t written_mask = 0;
  uint64_t used_mask = 0;
  uint16_t use_weight[64];
  memset(use_weight, 0, sizeof(use_weight));
  while (bc_len < JIT_MAX_BC) {
    uint64_t w = code[bc_len++];
    uint8_t op = PUDU_DECODE_OP(w);
    if (op == PUDU_OP_HALT) break;
    uint16_t d  = PUDU_DECODE_DST(w);
    uint16_t s1 = PUDU_DECODE_SRC1(w);
    uint16_t s2 = PUDU_DECODE_SRC2(w);
    if (op == PUDU_OP_LOAD_IMM) {
      bc_len++;
      if (d >= 2047U) return -1;
      if (d < 64U) { written_mask |= (1ULL << d); used_mask |= (1ULL << d); }
      continue;
    }
    if (op == PUDU_OP_ARRAY_SET) {
      if (d >= 1024U || s1 >= 2047U || s2 >= 2047U) return -1;
      if (d < 64U) agg_mask |= (1ULL << d);
      if (s1 < 64U) { int_mask |= (1ULL << s1); used_mask |= (1ULL << s1); }
      if (s1 < 64U) read_count[s1]++; use_weight[s1]++;
      if (s2 < 64U && !(agg_mask & (1ULL << s2))) used_mask |= (1ULL << s2);
      if (s2 < 64U) read_count[s2]++; use_weight[s2]++;
      continue;
    }
    if (op == PUDU_OP_GET_FIELD || op == PUDU_OP_GET_VARIANT_FIELD) {
      if (d >= 2047U || s1 >= 1024U || s2 >= 2047U) return -1;
      if (s1 < 64U) agg_mask |= (1ULL << s1);
      if (d < 64U)  { written_mask |= (1ULL << d); used_mask |= (1ULL << d); }
      continue;
    }
    if (op == PUDU_OP_ARRAY_GET) {
      if (d >= 2047U || s1 >= 1024U || s2 >= 2047U) return -1;
      if (s1 < 64U) agg_mask |= (1ULL << s1);
      if (s2 < 64U) { int_mask |= (1ULL << s2); used_mask |= (1ULL << s2); }
      if (s2 < 64U) read_count[s2]++; use_weight[s2]++;
      continue;
    }
    if (op == PUDU_OP_ARRAY_LEN || op == PUDU_OP_STR_LEN) {
      if (d >= 2047U || s1 >= 1024U) return -1;
      if (s1 < 64U) agg_mask |= (1ULL << s1);
      if (d < 64U)  { int_mask |= (1ULL << d); written_mask |= (1ULL << d); used_mask |= (1ULL << d); }
      continue;
    }
    if (op == PUDU_OP_STR_EQ) {
      if (d >= 2047U || s1 >= 1024U || s2 >= 1024U) return -1;
      if (s1 < 64U) agg_mask |= (1ULL << s1);
      if (s2 < 64U) agg_mask |= (1ULL << s2);
      if (d < 64U)  { int_mask |= (1ULL << d); written_mask |= (1ULL << d); used_mask |= (1ULL << d); }
      continue;
    }
    if (op == PUDU_OP_SET_FIELD) {
      if (d >= 1024U || s1 >= 2047U || s2 >= 2047U) return -1;
      if (d < 64U) agg_mask |= (1ULL << d);
      if (s2 < 64U && !(agg_mask & (1ULL << s2))) { used_mask |= (1ULL << s2); use_weight[s2]++; }
      if (s2 < 64U) read_count[s2]++;
      continue;
    }
    if (op == PUDU_OP_MAKE_VARIANT) {
      if (d >= 1024U || s2 >= 2047U) return -1;
      if (d < 64U) agg_mask |= (1ULL << d);
      if (s2 < 64U && !(agg_mask & (1ULL << s2))) { used_mask |= (1ULL << s2); use_weight[s2]++; }
      if (s2 < 64U) read_count[s2]++;
      continue;
    }
    if (op == PUDU_OP_BYTES_AT) {
      if (d >= 1024U || s1 >= 1024U || s2 >= 2047U) return -1;
      if (d < 64U) agg_mask |= (1ULL << d);
      if (s1 < 64U) agg_mask |= (1ULL << s1);
      if (s2 < 64U) { int_mask |= (1ULL << s2); used_mask |= (1ULL << s2); read_count[s2]++; use_weight[s2]++; }
      continue;
    }
    if (op == PUDU_OP_VARIANT_EQ) {
      if (d >= 2047U || s1 >= 1024U || s2 >= 1024U) return -1;
      if (s1 < 64U) agg_mask |= (1ULL << s1);
      if (s2 < 64U) agg_mask |= (1ULL << s2);
      if (d < 64U) { int_mask |= (1ULL << d); written_mask |= (1ULL << d); used_mask |= (1ULL << d); }
      continue;
    }
    if (op == PUDU_OP_GET_TAG) {
      if (d >= 2047U || s1 >= 1024U) return -1;
      if (s1 < 64U) agg_mask |= (1ULL << s1);
      if (d < 64U) { int_mask |= (1ULL << d); written_mask |= (1ULL << d); used_mask |= (1ULL << d); use_weight[d]++; }
      continue;
    }
    if (op == PUDU_OP_GET_PAYLOAD) {
      if (d >= 2047U || s1 >= 1024U) return -1;
      if (s1 < 64U) agg_mask |= (1ULL << s1);
      if (d < 64U) { written_mask |= (1ULL << d); used_mask |= (1ULL << d); use_weight[d]++; }
      continue;
    }
    if (op == PUDU_OP_CHECK_RANGE) {
      if (d >= 2047U || s1 >= PUDU_RANGE_COUNT) return -1;
      if (d < 64U) { int_mask |= (1ULL << d); used_mask |= (1ULL << d); read_count[d]++; use_weight[d]++; }
      continue;
    }
    if (op == PUDU_OP_WRAP) {
      if (d >= 2047U || s1 >= 2047U || s2 >= PUDU_RANGE_COUNT) return -1;
      if (d < 64U)  { int_mask |= (1ULL << d); written_mask |= (1ULL << d); used_mask |= (1ULL << d); }
      if (s1 < 64U) { int_mask |= (1ULL << s1); used_mask |= (1ULL << s1); read_count[s1]++; use_weight[s1]++; }
      continue;
    }
    if (op == PUDU_OP_SHIFT_CHECK) {
      if (s1 >= 2047U || s2 > 64U) return -1;
      if (s1 < 64U) { int_mask |= (1ULL << s1); used_mask |= (1ULL << s1); read_count[s1]++; use_weight[s1]++; }
      continue;
    }
    if (op == PUDU_OP_FSQRT || op == PUDU_OP_FABS) {
      if (d >= 2047U || s1 >= 2047U) return -1;
      if (d < 64U)  { float_mask |= (1ULL << d);  written_mask |= (1ULL << d);  used_mask |= (1ULL << d); }
      if (s1 < 64U) { float_mask |= (1ULL << s1); used_mask |= (1ULL << s1); }
      if (s1 < 64U) read_count[s1]++; use_weight[s1]++;
      continue;
    }
    if (op > PUDU_OP_FCMP_EQ) return -1;
    if (d >= 2047U || s1 >= 2047U) return -1;
    if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ || op == PUDU_OP_JMP || op == PUDU_OP_LOOP_BACK) {
      if (s2 < JIT_MAX_BC) {
        is_target[s2] = 1;
        if (op == PUDU_OP_LOOP_BACK) is_back_target[s2] = 1;
      }
      if (op == PUDU_OP_JZ || op == PUDU_OP_JNZ) {
        if (s1 < 64U) { int_mask |= (1ULL << s1); used_mask |= (1ULL << s1); }
        if (s1 < 64U) read_count[s1]++; use_weight[s1]++;
      }
    } else if (op >= PUDU_OP_FADD && op <= PUDU_OP_FNEG) {
      if (op != PUDU_OP_FNEG && s2 >= 2047U) return -1;
      if (d < 64U)  { float_mask |= (1ULL << d);  written_mask |= (1ULL << d);  used_mask |= (1ULL << d); }
      if (s1 < 64U) { float_mask |= (1ULL << s1); used_mask |= (1ULL << s1); }
      if (s1 < 64U) read_count[s1]++; use_weight[s1]++;
      if (op != PUDU_OP_FNEG) {
        if (s2 < 64U) { float_mask |= (1ULL << s2); used_mask |= (1ULL << s2); }
        if (s2 < 64U) read_count[s2]++; use_weight[s2]++;
      }
    } else if (op >= PUDU_OP_FCMP_LT && op <= PUDU_OP_FCMP_EQ) {
      if (s2 >= 2047U) return -1;
      if (d < 64U)  { int_mask |= (1ULL << d);    written_mask |= (1ULL << d);  used_mask |= (1ULL << d); }
      if (s1 < 64U) { float_mask |= (1ULL << s1); used_mask |= (1ULL << s1); }
      if (s2 < 64U) { float_mask |= (1ULL << s2); used_mask |= (1ULL << s2); }
      if (s1 < 64U) read_count[s1]++; use_weight[s1]++;
      if (s2 < 64U) read_count[s2]++; use_weight[s2]++;
    } else if (op == PUDU_OP_MOV) {
      if (d < 64U)  { written_mask |= (1ULL << d); used_mask |= (1ULL << d); }
      if (s1 < 64U) used_mask |= (1ULL << s1);
      if (s1 < 64U) read_count[s1]++; use_weight[s1]++;
    } else {
      if (s2 >= 2047U) return -1;
      if (d < 64U)  { int_mask |= (1ULL << d);  written_mask |= (1ULL << d);  used_mask |= (1ULL << d); }
      if (s1 < 64U) { int_mask |= (1ULL << s1); used_mask |= (1ULL << s1); }
      if (s1 < 64U) read_count[s1]++; use_weight[s1]++;
      if (op != PUDU_OP_NEG && op != PUDU_OP_NOT && op != PUDU_OP_BIT_NOT) {
        if (s2 < 64U) { int_mask |= (1ULL << s2); used_mask |= (1ULL << s2); }
        if (s2 < 64U) read_count[s2]++; use_weight[s2]++;
      }
    }
  }
  if (bc_len == 0 || bc_len >= JIT_MAX_BC) return -1;

  /* Propagate float/int classification across MOV edges. */
  for (int pass = 0; pass < 3; pass++) {
    for (uint32_t i = 0; i < bc_len; i++) {
      uint64_t w = code[i];
      uint8_t op = PUDU_DECODE_OP(w);
      if (op == PUDU_OP_LOAD_IMM) { i++; continue; }
      if (op == PUDU_OP_MOV) {
        uint16_t d = PUDU_DECODE_DST(w), s1 = PUDU_DECODE_SRC1(w);
        if (d < 64U && s1 < 64U) {
          if ((float_mask & (1ULL << d)) || (float_mask & (1ULL << s1))) {
            float_mask |= (1ULL << d) | (1ULL << s1);
          }
          if ((int_mask & (1ULL << d)) || (int_mask & (1ULL << s1))) {
            int_mask |= (1ULL << d) | (1ULL << s1);
          }
          if ((agg_mask & (1ULL << d)) || (agg_mask & (1ULL << s1))) {
            agg_mask |= (1ULL << d) | (1ULL << s1);
          }
        }
      }
    }
  }
  /* Mark non-aggregate destinations of OP_ARRAY_GET as written/used. */
  for (uint32_t i = 0; i < bc_len; i++) {
    uint64_t w = code[i];
    uint8_t op = PUDU_DECODE_OP(w);
    if (op == PUDU_OP_LOAD_IMM) { i++; continue; }
    if (op == PUDU_OP_ARRAY_GET) {
      uint16_t d = PUDU_DECODE_DST(w);
      if (d < 64U && !(agg_mask & (1ULL << d))) {
        written_mask |= (1ULL << d);
        used_mask |= (1ULL << d);
      }
    }
  }
  used_mask &= ~agg_mask;
  if ((float_mask & int_mask) != 0ULL || (agg_mask & (float_mask | int_mask)) != 0ULL) return -1;
  uint8_t xmap[64], dmap[64];
  /* A hardware register holds a payload word alone, so only a register some
     instruction shows to be a scalar gets one. One that is only moved, read or
     stored may be an aggregate, whose length or tag is in its slot's header. */
  assign_hot_hw(used_mask & int_mask, use_weight, xmap);
  assign_hot_hw(used_mask & float_mask, use_weight, dmap);

  uint64_t hash = at->hash;
  uint32_t mode = at->mode;
  uint32_t bound_mode = mode & ~JIT_TAGGED_MODE;
  jit_cache_meta_t *meta = at->meta;
  uint32_t *buf = at->buf;

  uint32_t bc_to_a64[JIT_MAX_BC];
  jit_patch_t patches[JIT_MAX_BC];
  uint32_t patch_count = 0;

  jit_emit_t e = { buf, 0, 0 };
  jit_begin_write();

  emit32(&e, 0xA9BF7BFDU); /* STP x29, x30, [sp, #-16]! */
  emit32(&e, 0xA9BF53F3U); /* STP x19, x20, [sp, #-16]! */
  emit32(&e, 0xA9BF5BF5U); /* STP x21, x22, [sp, #-16]! */
  emit32(&e, 0xA9BF73FBU); /* STP x27, x28, [sp, #-16]! */
  emit32(&e, 0xAA0003F3U); /* MOV x19, x0 (vals) */
  emit32(&e, 0xAA0103F4U); /* MOV x20, x1 (bound) */
  emit32(&e, 0xAA0203F5U); /* MOV x21, x2 (fault_pc) */
  emit32(&e, 0xD2800016U); /* MOV x22, #0 (iters) */

  /* Preload frequency-ranked hardware D and X registers once before loop entry. */
  for (uint16_t r = 0; r < 64U; r++) {
    if (dmap[r] != 0xFFU) emit32(&e, a64_ldr_d_x19_t(hw_dreg(dmap[r]), r));
    else if (xmap[r] != 0xFFU) emit32(&e, a64_ldr_x_x19_t(xmap[r], r));
  }

  uint32_t pc = 0;
  while (pc < bc_len && !e.oom) {
    if (is_back_target[pc]) {
      while ((e.len & 3U) != 0U) emit32(&e, a64_nop());
    }
    bc_to_a64[pc] = e.len;
    uint64_t insn = code[pc];
    uint8_t op = PUDU_DECODE_OP(insn);
    uint16_t dst = PUDU_DECODE_DST(insn);
    uint16_t s1  = PUDU_DECODE_SRC1(insn);
    uint16_t s2  = PUDU_DECODE_SRC2(insn);

    switch (op) {
      case PUDU_OP_HALT:
        for (uint16_t r = 0; r < 64U; r++) {
          if (!(written_mask & (1ULL << r))) continue;
          if (dmap[r] != 0xFFU) emit32(&e, a64_str_d_x19_t(hw_dreg(dmap[r]), r));
          else if (xmap[r] != 0xFFU) emit32(&e, a64_str_x_x19_t(xmap[r], r));
        }
        emit32(&e, a64_movz(0, PUDU_VM_OK, 0));
        emit_loop_epilogue(&e);
        pc++;
        break;
      case PUDU_OP_LOAD_IMM: {
        if (dst < 64U && dmap[dst] != 0xFFU) {
          emit_mov_imm64(&e, 16, code[pc + 1]);
          emit32(&e, a64_fmov_d_x(hw_dreg(dmap[dst]), 16));
        } else {
          uint8_t rd = dst_x_t(xmap, dst, 16);
          emit_mov_imm64(&e, rd, code[pc + 1]);
          commit_x_t(&e, xmap, dst, rd);
        }
        pc += 2;
        break;
      }
      case PUDU_OP_MOV: {
        int is_f = (dst < 64U && (float_mask & (1ULL << dst))) || (s1 < 64U && (float_mask & (1ULL << s1)));
        if (is_f) {
          uint8_t d1 = load_d_t(&e, dmap, s1, 24);
          uint8_t dd = dst_d_t(dmap, dst, 24);
          if (dd != d1) emit32(&e, a64_fmov(dd, d1));
          commit_d_t(&e, dmap, dst, dd);
        } else if ((s1 >= 64U || xmap[s1] == 0xFFU) && (dst >= 64U || xmap[dst] == 0xFFU)) {
          /* Both slots live in the frame: copy the header too, since an
             aggregate's kind and length (a variant's tag) sit there. */
          emit32(&e, a64_ldr_x_hdr_x19_t(16, s1));
          emit32(&e, a64_ldr_x_x19_t(17, s1));
          emit32(&e, a64_str_x_hdr_x19_t(16, dst));
          emit32(&e, a64_str_x_x19_t(17, dst));
        } else {
          uint8_t r1 = load_x_t(&e, xmap, s1, 16);
          uint8_t rd = dst_x_t(xmap, dst, 16);
          if (rd != r1) emit32(&e, a64_mov_reg(rd, r1));
          commit_x_t(&e, xmap, dst, rd);
        }
        pc++;
        break;
      }
      case PUDU_OP_ADD: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_adds(rd, r1, r2));
        JIT_SKIP_IF(7 /* VC */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_ADD); });
        commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_SUB: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_subs(rd, r1, r2));
        JIT_SKIP_IF(7 /* VC */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_SUB); });
        commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_MUL: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17);
        emit32(&e, a64_mul(28, r1, r2));
        emit32(&e, a64_smulh(16, r1, r2));
        emit32(&e, a64_cmp_asr63(16, 28));
        JIT_SKIP_IF(0 /* EQ */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_MUL); });
        if (dst < 64U && xmap[dst] != 0xFFU) emit32(&e, a64_mov_reg(xmap[dst], 28));
        else emit32(&e, a64_str_x_x19_t(28, dst));
        pc++; break;
      }
      case PUDU_OP_DIV: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        JIT_SKIP_CBNZ(r2, { emit_loop_fault_ret(&e, pc, PUDU_VM_DIV_ZERO); });
        emit32(&e, a64_cmn_imm1(r2));
        JIT_SKIP_IF(1 /* NE */, {
          emit_mov_imm64(&e, 28, 0x8000000000000000ULL);
          emit32(&e, a64_cmp(r1, 28));
          JIT_SKIP_IF(1 /* NE */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_DIV); });
        });
        emit32(&e, a64_sdiv(rd, r1, r2));
        commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_REM: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        JIT_SKIP_CBNZ(r2, { emit_loop_fault_ret(&e, pc, PUDU_VM_DIV_ZERO); });
        emit32(&e, a64_cmn_imm1(r2));
        uint32_t br_ne = e.len; emit32(&e, 0);
        emit32(&e, a64_movz(rd, 0, 0));
        uint32_t br_done = e.len; emit32(&e, 0);
        e.buf[br_ne] = a64_b_cond(1 /* NE */, (int32_t)(e.len - br_ne));
        emit32(&e, a64_sdiv(28, r1, r2));
        emit32(&e, a64_msub(rd, 28, r2, r1));
        e.buf[br_done] = a64_b((int32_t)(e.len - br_done));
        commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_NEG: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_subs(rd, 31, r1));
        JIT_SKIP_IF(7 /* VC */, { emit_loop_fault_ret(&e, pc, PUDU_VM_OVERFLOW_NEG); });
        commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_FADD: {
        uint8_t d1 = load_d_t(&e, dmap, s1, 24), d2 = load_d_t(&e, dmap, s2, 25), dd = dst_d_t(dmap, dst, 26);
        emit32(&e, a64_fadd(dd, d1, d2)); commit_d_t(&e, dmap, dst, dd); pc++; break;
      }
      case PUDU_OP_FSUB: {
        uint8_t d1 = load_d_t(&e, dmap, s1, 24), d2 = load_d_t(&e, dmap, s2, 25), dd = dst_d_t(dmap, dst, 26);
        emit32(&e, a64_fsub(dd, d1, d2)); commit_d_t(&e, dmap, dst, dd); pc++; break;
      }
      case PUDU_OP_FMUL: {
        uint8_t d1 = load_d_t(&e, dmap, s1, 24), d2 = load_d_t(&e, dmap, s2, 25), dd = dst_d_t(dmap, dst, 26);
        emit32(&e, a64_fmul(dd, d1, d2)); commit_d_t(&e, dmap, dst, dd); pc++; break;
      }
      case PUDU_OP_FDIV: {
        uint8_t d1 = load_d_t(&e, dmap, s1, 24), d2 = load_d_t(&e, dmap, s2, 25), dd = dst_d_t(dmap, dst, 26);
        emit32(&e, a64_fdiv(dd, d1, d2)); commit_d_t(&e, dmap, dst, dd); pc++; break;
      }
      case PUDU_OP_FNEG: {
        uint8_t d1 = load_d_t(&e, dmap, s1, 24), dd = dst_d_t(dmap, dst, 26);
        emit32(&e, a64_fneg(dd, d1)); commit_d_t(&e, dmap, dst, dd); pc++; break;
      }
      case PUDU_OP_FSQRT: {
        uint8_t d1 = load_d_t(&e, dmap, s1, 24), dd = dst_d_t(dmap, dst, 26);
        emit32(&e, a64_fsqrt(dd, d1)); commit_d_t(&e, dmap, dst, dd); pc++; break;
      }
      case PUDU_OP_FABS: {
        uint8_t d1 = load_d_t(&e, dmap, s1, 24), dd = dst_d_t(dmap, dst, 26);
        emit32(&e, a64_fabs(dd, d1)); commit_d_t(&e, dmap, dst, dd); pc++; break;
      }
      case PUDU_OP_FCMP_LT:
      case PUDU_OP_FCMP_LE:
      case PUDU_OP_FCMP_EQ: {
        static const uint8_t fconds[3] = { 0x4 /* MI */, 0x9 /* LS */, 0x0 /* EQ */ };
        uint8_t cond = fconds[op - PUDU_OP_FCMP_LT];
        uint8_t d1 = load_d_t(&e, dmap, s1, 24), d2 = load_d_t(&e, dmap, s2, 25);
        emit32(&e, a64_fcmp(d1, d2));
        if (pc + 1 < bc_len && !is_target[pc + 1] && dst < 64U && read_count[dst] == 1U) {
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
        uint8_t rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_cset(rd, cond));
        commit_x_t(&e, xmap, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_CMP_LT:
      case PUDU_OP_CMP_LE:
      case PUDU_OP_CMP_GT:
      case PUDU_OP_CMP_GE:
      case PUDU_OP_CMP_EQ:
      case PUDU_OP_CMP_NE: {
        static const uint8_t conds[6] = { 0xB, 0xD, 0xC, 0xA, 0x0, 0x1 };
        uint8_t cond = conds[op - PUDU_OP_CMP_LT];
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17);
        emit32(&e, a64_cmp(r1, r2));
        if (pc + 1 < bc_len && !is_target[pc + 1] && dst < 64U && read_count[dst] == 1U) {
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
        uint8_t rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_cset(rd, cond));
        commit_x_t(&e, xmap, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_NOT: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_cmp(r1, 31));
        emit32(&e, a64_cset(rd, 0x0));
        commit_x_t(&e, xmap, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_JZ: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16);
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 1, r1 };
        emit32(&e, 0);
        pc++;
        break;
      }
      case PUDU_OP_JNZ: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16);
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 2, r1 };
        emit32(&e, 0);
        pc++;
        break;
      }
      case PUDU_OP_JMP:
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 0, 0 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_LOOP_BACK:
        if (bound_mode == PUDU_VM_COUNTED) {
          emit32(&e, a64_add_imm(22, 22, 1));
          emit32(&e, a64_cmp(22, 20));
          JIT_SKIP_IF(0xD /* LE */, { emit_loop_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT); });
        } else if (bound_mode == PUDU_VM_WATCHED) {
          emit32(&e, 0xB9400296U); /* LDR w22, [x20] */
          JIT_SKIP_CBNZ(22, { emit_loop_fault_ret(&e, pc, PUDU_VM_STEP_LIMIT); });
        }
        patches[patch_count++] = (jit_patch_t){ e.len, s2, 0, 0 };
        emit32(&e, 0);
        pc++;
        break;
      case PUDU_OP_BIT_AND: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_and(rd, r1, r2)); commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_BIT_OR: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_orr(rd, r1, r2)); commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_BIT_XOR: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_eor(rd, r1, r2)); commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_BIT_NOT: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_mvn(rd, r1)); commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_SHL: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_lslv(rd, r1, r2)); commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_SHR: {
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), r2 = load_x_t(&e, xmap, s2, 17), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_asrv(rd, r1, r2)); commit_x_t(&e, xmap, dst, rd); pc++; break;
      }
      case PUDU_OP_ARRAY_LEN:
      case PUDU_OP_STR_LEN: {
        uint8_t rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_ldr_w_len_x19_t(rd, s1));
        commit_x_t(&e, xmap, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_GET_FIELD:
      case PUDU_OP_GET_VARIANT_FIELD: {
        if (op == PUDU_OP_GET_FIELD) {
          emit32(&e, a64_ldr_w_len_x19_t(16, s1));
          emit32(&e, a64_cmp_imm(16, s2));
          JIT_SKIP_IF(0x8 /* HI */, { emit_loop_fault_ret(&e, pc, PUDU_VM_INDEX_OOB); });
        }
        emit32(&e, a64_ldr_x_x19_t(16, s1));
        if (dst < 64U && dmap[dst] != 0xFFU) {
          emit32(&e, a64_ldr_d_field(hw_dreg(dmap[dst]), 16, s2));
        } else if (dst < 64U && xmap[dst] != 0xFFU) {
          emit32(&e, a64_ldr_x_field(xmap[dst], 16, s2));
        } else {
          emit_slot_from_item(&e, dst, 16, s2);
        }
        pc++;
        break;
      }
      case PUDU_OP_ARRAY_GET: {
        uint8_t rIdx = load_x_t(&e, xmap, s2, 16);
        emit32(&e, a64_ldr_w_len_x19_t(17, s1));
        emit32(&e, a64_cmp(rIdx, 17));
        JIT_SKIP_IF(0x3 /* LO */, { emit_loop_fault_ret(&e, pc, PUDU_VM_INDEX_OOB); });
        emit32(&e, a64_ldr_x_x19_t(17, s1));
        emit32(&e, a64_add_lsl4(17, 17, rIdx));
        if (dst < 64U && dmap[dst] != 0xFFU) {
          emit32(&e, a64_ldr_d_field(hw_dreg(dmap[dst]), 17, 0));
        } else if (dst < 64U && xmap[dst] != 0xFFU) {
          emit32(&e, a64_ldr_x_field(xmap[dst], 17, 0));
        } else {
          emit_slot_from_item(&e, dst, 17, 0);
        }
        pc++;
        break;
      }
      case PUDU_OP_STR_EQ: {
        uint8_t rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_ldr_w_len_x19_t(16, s1));
        emit32(&e, a64_ldr_w_len_x19_t(17, s2));
        emit32(&e, a64_cmp(16, 17));
        uint32_t br_ne1 = e.len; emit32(&e, 0);
        uint32_t br_eq0 = e.len; emit32(&e, 0);
        emit32(&e, a64_mov_reg(27, 16));
        emit32(&e, a64_ldr_x_x19_t(16, s1));
        emit32(&e, a64_ldr_x_x19_t(17, s2));
        emit32(&e, a64_cmp(16, 17));
        uint32_t br_eq1 = e.len; emit32(&e, 0);
        /* 8-byte SWAR loop for strings >= 8 bytes. */
        uint32_t word_loop = e.len;
        emit32(&e, a64_cmp_imm(27, 8));
        uint32_t br_tail = e.len; emit32(&e, 0); /* B.LO byte_check */
        emit32(&e, 0xF840861CU); /* LDR x28, [x16], #8 */
        emit32(&e, 0xF840863EU); /* LDR x30, [x17], #8 */
        emit32(&e, a64_cmp(28, 30));
        uint32_t br_ne_w = e.len; emit32(&e, 0);
        emit32(&e, a64_sub_imm(27, 27, 8));
        emit32(&e, a64_b((int32_t)(word_loop - e.len)));
        /* Tail byte loop for remaining 0..7 bytes. */
        e.buf[br_tail] = a64_b_cond(0x3 /* LO */, (int32_t)(e.len - br_tail));
        uint32_t br_eq2 = e.len; emit32(&e, 0); /* CBZ x27, is_eq */
        uint32_t loop_top = e.len;
        emit32(&e, 0x3840161CU); /* LDRB w28, [x16], #1 */
        emit32(&e, 0x3840163EU); /* LDRB w30, [x17], #1 */
        emit32(&e, a64_cmp(28, 30));
        uint32_t br_ne2 = e.len; emit32(&e, 0);
        emit32(&e, 0xF100077BU); /* SUBS x27, x27, #1 */
        emit32(&e, a64_b_cond(1 /* NE */, (int32_t)(loop_top - e.len)));
        e.buf[br_eq0] = a64_cbz(16, (int32_t)(e.len - br_eq0));
        e.buf[br_eq1] = a64_b_cond(0 /* EQ */, (int32_t)(e.len - br_eq1));
        e.buf[br_eq2] = a64_cbz(27, (int32_t)(e.len - br_eq2));
        emit32(&e, a64_movz(rd, 1, 0));
        uint32_t br_done = e.len; emit32(&e, 0);
        e.buf[br_ne1]  = a64_b_cond(1 /* NE */, (int32_t)(e.len - br_ne1));
        e.buf[br_ne_w] = a64_b_cond(1 /* NE */, (int32_t)(e.len - br_ne_w));
        e.buf[br_ne2]  = a64_b_cond(1 /* NE */, (int32_t)(e.len - br_ne2));
        emit32(&e, a64_movz(rd, 0, 0));
        e.buf[br_done] = a64_b((int32_t)(e.len - br_done));
        commit_x_t(&e, xmap, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_ARRAY_SET: {
        uint8_t rIdx = load_x_t(&e, xmap, s1, 16);
        emit32(&e, a64_ldr_w_len_x19_t(17, dst));
        emit32(&e, a64_cmp(rIdx, 17));
        JIT_SKIP_IF(0x3 /* LO */, { emit_loop_fault_ret(&e, pc, PUDU_VM_INDEX_OOB); });
        emit32(&e, a64_ldr_x_x19_t(17, dst));
        emit32(&e, a64_add_lsl4(17, 17, rIdx));
        if (s2 < 64U && dmap[s2] != 0xFFU) {
          emit32(&e, a64_str_d_field(hw_dreg(dmap[s2]), 17, 0));
        } else if (s2 < 64U && xmap[s2] != 0xFFU) {
          emit32(&e, a64_str_x_field(xmap[s2], 17, 0));
        } else {
          emit_item_from_slot(&e, 17, 0, s2);
        }
        pc++;
        break;
      }
      case PUDU_OP_SET_FIELD: {
        emit32(&e, a64_ldr_w_len_x19_t(17, dst));
        emit32(&e, a64_cmp_imm(17, s1));
        JIT_SKIP_IF(0x8 /* HI */, { emit_loop_fault_ret(&e, pc, PUDU_VM_INDEX_OOB); });
        emit32(&e, a64_ldr_x_x19_t(17, dst));
        if (s2 < 64U && dmap[s2] != 0xFFU) {
          emit32(&e, a64_str_d_field(hw_dreg(dmap[s2]), 17, s1));
        } else if (s2 < 64U && xmap[s2] != 0xFFU) {
          emit32(&e, a64_str_x_field(xmap[s2], 17, s1));
        } else {
          emit_item_from_slot(&e, 17, s1, s2);
        }
        pc++;
        break;
      }
      case PUDU_OP_MAKE_VARIANT: {
        uint64_t hdr = 8ULL | ((uint64_t)s1 << 32); /* PUDU_VAL_VARIANT = 8 */
        emit_mov_imm64(&e, 28, hdr);
        emit32(&e, a64_str_x_hdr_x19_t(28, dst));
        if (s2 < 64U && dmap[s2] != 0xFFU) {
          emit32(&e, a64_str_d_x19_t(hw_dreg(dmap[s2]), dst));
        } else {
          uint8_t r2 = load_x_t(&e, xmap, s2, 16);
          emit32(&e, a64_str_x_x19_t(r2, dst));
        }
        pc++;
        break;
      }
      case PUDU_OP_BYTES_AT: {
        uint8_t rIdx = load_x_t(&e, xmap, s2, 16);
        emit32(&e, a64_ldr_w_len_x19_t(17, s1));
        emit32(&e, a64_movz(27, 0, 0));
        emit32(&e, a64_movz(28, 8, 0)); /* PUDU_VAL_VARIANT = 8 */
        emit32(&e, a64_cmp(rIdx, 17));
        /* Unsigned, so an index below zero is past the end too. */
        JIT_SKIP_IF(0x2 /* HS */, {
          emit32(&e, a64_ldr_x_x19_t(17, s1));
          emit32(&e, a64_ldrb_index(27, 17, rIdx));
          emit32(&e, a64_movk(28, 1, 2));
        });
        emit32(&e, a64_str_x_hdr_x19_t(28, dst));
        emit32(&e, a64_str_x_x19_t(27, dst));
        pc++;
        break;
      }
      case PUDU_OP_VARIANT_EQ: {
        uint8_t rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_ldr_w_len_x19_t(16, s1));
        emit32(&e, a64_ldr_w_len_x19_t(17, s2));
        emit32(&e, a64_cmp(16, 17));
        JIT_SKIP_IF(0x1 /* NE */, {
          emit32(&e, a64_ldr_x_x19_t(16, s1));
          emit32(&e, a64_ldr_x_x19_t(17, s2));
          emit32(&e, a64_cmp(16, 17));
        });
        emit32(&e, a64_cset(rd, 0x0));
        commit_x_t(&e, xmap, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_GET_TAG: {
        uint8_t rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_ldr_w_len_x19_t(rd, s1));
        commit_x_t(&e, xmap, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_CHECK_RANGE: {
        const pudu_range_t *range = &pudu_range_table[s1];
        uint8_t rv = load_x_t(&e, xmap, dst, 16);
        if (range->is_signed) {
          emit32(&e, a64_extend_low(17, rv, range->bits, 1U));
          emit32(&e, a64_cmp(17, rv));
        } else {
          emit32(&e, 0xD340FC00U | (range->bits << 16) | ((uint32_t)rv << 5) | 17U); /* LSR x17, rv, #bits */
          emit32(&e, a64_cmp_imm(17, 0));
        }
        JIT_SKIP_IF(0x0 /* EQ */, { emit_loop_fault_ret(&e, pc, PUDU_VM_RANGE); });
        pc++;
        break;
      }
      case PUDU_OP_WRAP: {
        const pudu_range_t *range = &pudu_range_table[s2];
        uint8_t r1 = load_x_t(&e, xmap, s1, 16), rd = dst_x_t(xmap, dst, 28);
        emit32(&e, a64_extend_low(rd, r1, range->bits, range->is_signed));
        commit_x_t(&e, xmap, dst, rd);
        pc++;
        break;
      }
      case PUDU_OP_SHIFT_CHECK: {
        uint8_t rc = load_x_t(&e, xmap, s1, 16);
        if (dst == 0U) {
          emit32(&e, a64_cmp_imm(rc, 0));
          JIT_SKIP_IF(0xA /* GE */, { emit_loop_fault_ret(&e, pc, PUDU_VM_SHIFT_NEGATIVE); });
        }
        emit32(&e, a64_cmp_imm(rc, s2));
        JIT_SKIP_IF(0x3 /* LO */, { emit_loop_fault_ret(&e, pc, PUDU_VM_SHIFT_WIDE); });
        pc++;
        break;
      }
      case PUDU_OP_GET_PAYLOAD: {
        if (dst < 64U && dmap[dst] != 0xFFU) {
          emit32(&e, a64_ldr_d_x19_t(hw_dreg(dmap[dst]), s1));
        } else {
          uint8_t rd = dst_x_t(xmap, dst, 28);
          emit32(&e, a64_ldr_x_x19_t(rd, s1));
          commit_x_t(&e, xmap, dst, rd);
        }
        pc++;
        break;
      }
      default:
        e.oom = 1;
        break;
    }
  }

  if (e.oom) return jit_abandon(meta, buf);

  for (uint32_t i = 0; i < patch_count; i++) {
    uint32_t from = patches[i].insn_idx;
    uint32_t tbc = patches[i].target_bc;
    if (tbc >= bc_len) return jit_abandon(meta, buf);
    int32_t delta = (int32_t)bc_to_a64[tbc] - (int32_t)from;
    if (patches[i].kind == 0) buf[from] = a64_b(delta);
    else if (patches[i].kind == 1) buf[from] = a64_cbz(patches[i].reg, delta);
    else if (patches[i].kind == 2) buf[from] = a64_cbnz(patches[i].reg, delta);
    else if (patches[i].kind == 4) buf[from] = a64_b_cond(patches[i].reg, delta);
  }

  jit_end_write(buf, (size_t)e.len * 4U);

  meta->hash = hash;
  meta->bc_len = bc_len;
  meta->mode = mode;
  memcpy(meta->bc_copy, code, (size_t)bc_len * sizeof(uint64_t));

  pudu_jit_tagged_fn fn = (pudu_jit_tagged_fn)(void *)buf;
  return fn(vals, pudu_vm_bound_word(limit, running), fault_pc);
}

int32_t pudu_vm_jit_exec_tagged(
    const uint64_t * restrict code,
    void * restrict vals,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  jit_place_t at;
  if (!jit_place(code, JIT_TAGGED_MODE | pudu_vm_bound_mode(limit, running), &at)) return -1;
  if (PUDU_LIKELY(jit_holds(&at, code))) {
    pudu_jit_tagged_fn fn = (pudu_jit_tagged_fn)(void *)at.buf;
    return fn(vals, pudu_vm_bound_word(limit, running), fault_pc);
  }
  uint64_t *refused = &tls_jit_refused[(at.hash >> 32) & (JIT_REFUSED_SLOTS - 1U)];
  if (*refused == at.hash) return -1;
  int32_t st = jit_generate_tagged(&at, code, vals, limit, running, fault_pc);
  if (st < 0) *refused = at.hash;
  return st;
}

#else

#include "pudu_vm_jit_x64.h"

int32_t pudu_vm_jit_exec_tagged(
    const uint64_t * restrict code,
    void * restrict vals,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
#if defined(__x86_64__) && (defined(__APPLE__) || defined(__linux__))
  return pudu_vm_jit_exec_tagged_x64(code, vals, limit, running, fault_pc);
#else
  (void)code; (void)vals; (void)limit; (void)running; (void)fault_pc;
  return -1;
#endif
}

int32_t pudu_vm_jit_exec(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
#if defined(__x86_64__) && (defined(__APPLE__) || defined(__linux__))
  return pudu_vm_jit_exec_x64(code, regs, limit, running, fault_pc);
#else
  (void)code; (void)regs; (void)limit; (void)running; (void)fault_pc;
  return -1;
#endif
}

int32_t pudu_vm_jit_exec_call(
    const uint64_t * restrict code,
    int64_t * restrict regs,
    uint32_t reg_cap,
    uint32_t max_depth,
    uint32_t arity,
    int64_t limit,
    const int32_t * running,
    int32_t * restrict fault_pc)
{
  (void)code; (void)regs; (void)reg_cap; (void)max_depth; (void)arity; (void)limit; (void)running; (void)fault_pc;
  return -1;
}

#endif
