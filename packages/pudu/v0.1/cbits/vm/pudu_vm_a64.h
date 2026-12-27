/*
 * Layer 0: pudu_vm_a64.h — AArch64 instruction encoders.
 *
 * A `_t` encoder addresses the payload word of a tagged slot from x19, `_hdr`
 * its first word, and `_field` and `_item_hdr` those of a slot from any base.
 *
 * Dependencies: standard C11 headers only.
 */

#ifndef PUDU_VM_A64_H
#define PUDU_VM_A64_H

#include <stdint.h>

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

static inline uint32_t a64_scvtf(uint8_t dd, uint8_t rn) { return 0x9E620000U | ((uint32_t)rn << 5) | dd; }
static inline uint32_t a64_fcvtzs(uint8_t rd, uint8_t dn) { return 0x9E780000U | ((uint32_t)dn << 5) | rd; }
static inline uint32_t a64_fmov_to_word(uint8_t rd, uint8_t dn) { return 0x9E660000U | ((uint32_t)dn << 5) | rd; }
static inline uint32_t a64_fmov_to_real(uint8_t dd, uint8_t rn) { return 0x9E670000U | ((uint32_t)rn << 5) | dd; }

/* Pairs, unsigned arithmetic and the mark of a slot nothing else points at. */
static inline uint32_t a64_pair(uint32_t op, uint8_t a, uint8_t b, uint8_t base, uint32_t words) {
  return op | ((words & 0x7FU) << 15) | ((uint32_t)b << 10) | ((uint32_t)base << 5) | a;
}
static inline uint32_t a64_stp(uint8_t a, uint8_t b, uint8_t base, uint32_t words) { return a64_pair(0xA9000000U, a, b, base, words); }
static inline uint32_t a64_ldp(uint8_t a, uint8_t b, uint8_t base, uint32_t words) { return a64_pair(0xA9400000U, a, b, base, words); }
static inline uint32_t a64_three(uint32_t op, uint8_t rd, uint8_t rn, uint8_t rm) {
  return op | ((uint32_t)rm << 16) | ((uint32_t)rn << 5) | rd;
}
static inline uint32_t a64_umulh(uint8_t rd, uint8_t rn, uint8_t rm) { return a64_three(0x9BC07C00U, rd, rn, rm); }
static inline uint32_t a64_udiv(uint8_t rd, uint8_t rn, uint8_t rm) { return a64_three(0x9AC00800U, rd, rn, rm); }
static inline uint32_t a64_lsrv(uint8_t rd, uint8_t rn, uint8_t rm) { return a64_three(0x9AC02400U, rd, rn, rm); }
static inline uint32_t a64_tst(uint8_t rn, uint8_t rm) { return a64_three(0xEA000000U, 31, rn, rm); }
static inline uint32_t a64_lsr_imm(uint8_t rd, uint8_t rn, uint32_t by) { return 0xD340FC00U | (by << 16) | ((uint32_t)rn << 5) | rd; }
static inline uint32_t a64_cmp_w_imm(uint8_t rn, uint32_t imm12) { return 0x7100001FU | (imm12 << 10) | ((uint32_t)rn << 5); }
static inline uint32_t a64_clear_sole(uint8_t rd, uint8_t rn) { return 0x9260F800U | ((uint32_t)rn << 5) | rd; }
static inline uint32_t a64_mark_sole(uint8_t rd, uint8_t rn) { return 0xB2610000U | ((uint32_t)rn << 5) | rd; }

#define A64_CBNZ_W0   0x35000000U
#define A64_TBZ_SOLE  0x36F80000U   /* branch when bit 31, the mark, is clear */
#define A64_BLR       0xD63F0000U

#endif /* PUDU_VM_A64_H */
