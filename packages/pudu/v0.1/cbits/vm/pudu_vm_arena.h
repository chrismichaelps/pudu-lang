/*
 * Layer 1: pudu_vm_arena.h — Linear 8-byte-aligned bump arena allocator
 * with overflow-safe rounding, hard capacity ceiling, lexical mark/restore,
 * and constant-time per-request reset.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#ifndef PUDU_VM_ARENA_H
#define PUDU_VM_ARENA_H

#include "pudu_vm_isa.h"
#include <string.h>

typedef struct {
  uint8_t *base;
  size_t   used;
  size_t   cap;
} pudu_arena_t;

static inline void pudu_arena_init(pudu_arena_t *a, uint8_t *buf, size_t cap) {
  a->base = buf;
  a->used = 0;
  a->cap  = cap;
}

static inline size_t pudu_arena_mark(const pudu_arena_t *a) {
  return a->used;
}

static inline void pudu_arena_restore(pudu_arena_t *a, size_t mark) {
  if (mark <= a->used) a->used = mark;
}

static inline void pudu_arena_reset(pudu_arena_t *a) {
  a->used = 0;
}

/* Overflow-safe 8-byte aligned bump allocation; returns NULL on OOM. */
static inline void *pudu_arena_alloc(pudu_arena_t *a, size_t n) {
  if (PUDU_UNLIKELY(n > SIZE_MAX - 7U)) return NULL;
  size_t aligned = (n + 7U) & ~(size_t)7U;
  if (PUDU_UNLIKELY(aligned > a->cap - a->used)) return NULL;
  void *ptr = a->base + a->used;
  a->used += aligned;
  return ptr;
}

/* Unaligned byte copy into arena (used for UTF-8 / HTML / HTTP / JSON slices). */
static inline uint8_t *pudu_arena_copy_bytes(pudu_arena_t *a, const uint8_t *src, size_t n) {
  uint8_t *dst = (uint8_t *)pudu_arena_alloc(a, n);
  if (PUDU_UNLIKELY(!dst)) return NULL;
  if (n > 0) memcpy(dst, src, n);
  return dst;
}

#endif /* PUDU_VM_ARENA_H */
