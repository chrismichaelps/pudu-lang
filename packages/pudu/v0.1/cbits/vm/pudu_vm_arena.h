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

/* A long text whose characters were counted, and how many it has. */
typedef struct {
  const uint8_t *bytes;
  int64_t        scalars;
  uint32_t       len;
} pudu_counted_t;

#define PUDU_COUNTED_TEXTS 8U
#define PUDU_COUNTED_MIN   64U

typedef struct {
  uint8_t *base;
  size_t   used;
  size_t   cap;
  pudu_counted_t counted[PUDU_COUNTED_TEXTS];
  uint32_t       counted_next;
} pudu_arena_t;

/* Bytes about to be written over may be the ones a count was taken of. */
static inline void pudu_arena_forget_counts(pudu_arena_t *a) {
  memset(a->counted, 0, sizeof a->counted);
  a->counted_next = 0U;
}

static inline void pudu_arena_init(pudu_arena_t *a, uint8_t *buf, size_t cap) {
  a->base = buf;
  a->used = 0;
  a->cap  = cap;
  pudu_arena_forget_counts(a);
}

static inline size_t pudu_arena_mark(const pudu_arena_t *a) {
  return a->used;
}

static inline void pudu_arena_restore(pudu_arena_t *a, size_t mark) {
  if (mark >= a->used) return;
  a->used = mark;
  /* A text outside the arena, or ending at or below the mark, keeps its count. */
  uintptr_t low = (uintptr_t)a->base, top = low + mark, end = low + a->cap;
  for (uint32_t i = 0; i < PUDU_COUNTED_TEXTS; i++) {
    uintptr_t at = (uintptr_t)a->counted[i].bytes;
    if (at >= low && at < end && at + a->counted[i].len > top) a->counted[i].len = 0U;
  }
}

static inline void pudu_arena_reset(pudu_arena_t *a) {
  a->used = 0;
  pudu_arena_forget_counts(a);
}

/* The first 8-byte boundary at or after the top. */
static inline size_t pudu_arena_aligned_top(const pudu_arena_t *a) {
  return (a->used + 7U) & ~(size_t)7U;
}

/* Overflow-safe 8-byte aligned bump allocation; returns NULL on OOM. */
static inline void *pudu_arena_alloc(pudu_arena_t *a, size_t n) {
  if (PUDU_UNLIKELY(n > SIZE_MAX - 7U)) return NULL;
  size_t start = pudu_arena_aligned_top(a);
  size_t aligned = (n + 7U) & ~(size_t)7U;
  if (PUDU_UNLIKELY(start > a->cap || aligned > a->cap - start)) return NULL;
  void *ptr = a->base + start;
  a->used = start + aligned;
  return ptr;
}

/* String bytes: the top is left exactly where the bytes end, so the bytes
   placed last, and only they, can grow in place. */
static inline uint8_t *pudu_arena_bytes(pudu_arena_t *a, size_t n) {
  size_t start = pudu_arena_aligned_top(a);
  if (PUDU_UNLIKELY(start > a->cap || n > a->cap - start)) return NULL;
  a->used = start + n;
  return a->base + start;
}

/* Appends `n` bytes at the top when `end` is exactly the top; 0 otherwise. */
static inline int pudu_arena_extend(pudu_arena_t *a, const uint8_t *end, const uint8_t *src, size_t n) {
  if (end != a->base + a->used || n > a->cap - a->used) return 0;
  if (n > 0) memcpy(a->base + a->used, src, n);
  a->used += n;
  return 1;
}

/* Unaligned byte copy into arena (used for UTF-8 / HTML / HTTP / JSON slices). */
static inline uint8_t *pudu_arena_copy_bytes(pudu_arena_t *a, const uint8_t *src, size_t n) {
  uint8_t *dst = (uint8_t *)pudu_arena_alloc(a, n);
  if (PUDU_UNLIKELY(!dst)) return NULL;
  if (n > 0) memcpy(dst, src, n);
  return dst;
}

#endif /* PUDU_VM_ARENA_H */
