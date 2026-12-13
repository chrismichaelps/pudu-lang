/*
 * Layer 2: pudu_vm_ops.h — Bounds-checked aggregate/string operations and
 * SWAR 64-bit byte-scanning helpers.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h), Layer 1 (pudu_vm_arena.h, pudu_vm_value.h).
 */

#ifndef PUDU_VM_OPS_H
#define PUDU_VM_OPS_H

#include "pudu_vm_arena.h"
#include "pudu_vm_isa.h"
#include "pudu_vm_value.h"
#include <string.h>

/* Broadcast a single byte across all 8 lanes of a 64-bit word. */
static inline uint64_t pudu_swar_broadcast(uint8_t b) {
  return (uint64_t)b * 0x0101010101010101ULL;
}

/* Non-zero iff any byte lane of `word` equals `target`. */
static inline uint64_t pudu_swar_has_byte(uint64_t word, uint8_t target) {
  uint64_t x = word ^ pudu_swar_broadcast(target);
  return (x - 0x0101010101010101ULL) & ~x & 0x8080808080808080ULL;
}

/* Non-zero iff any byte lane of `word` is strictly less than 0x20 (ASCII control). */
static inline uint64_t pudu_swar_has_ctrl(uint64_t word) {
  return (word - 0x2020202020202020ULL) & ~word & 0x8080808080808080ULL;
}

/* Unaligned-safe 64-bit little-endian/host word load (compiles to a single LDR). */
static inline uint64_t pudu_load_u64(const uint8_t *p) {
  uint64_t w;
  memcpy(&w, p, sizeof(w));
  return w;
}

static inline int pudu_val_str_eq(const pudu_val_t *a, const pudu_val_t *b) {
  if (a->len != b->len) return 0;
  if (a->len == 0 || a->as.bytes == b->as.bytes) return 1;
  return memcmp(a->as.bytes, b->as.bytes, a->len) == 0;
}

static inline pudu_vm_fault_t pudu_val_array_get(
    const pudu_val_t *arr, int64_t idx, pudu_val_t *out)
{
  if (PUDU_UNLIKELY(idx < 0 || (uint64_t)idx >= (uint64_t)arr->len)) {
    return PUDU_VM_INDEX_OOB;
  }
  *out = arr->as.items[(size_t)idx];
  return PUDU_VM_OK;
}

static inline pudu_vm_fault_t pudu_val_record_make(
    pudu_arena_t *arena, const pudu_val_t *src, uint32_t count, pudu_val_t *out)
{
  size_t bytes = (size_t)count * sizeof(pudu_val_t);
  pudu_val_t *fields = (pudu_val_t *)pudu_arena_alloc(arena, bytes);
  if (PUDU_UNLIKELY(!fields && count > 0)) return PUDU_VM_OOM;
  if (count > 0) memcpy(fields, src, bytes);
  *out = pudu_val_record(fields, count);
  return PUDU_VM_OK;
}

#endif /* PUDU_VM_OPS_H */
