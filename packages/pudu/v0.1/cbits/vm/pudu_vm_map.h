/*
 * Layer 1: pudu_vm_map.h — map of tagged values for the tagged VM, keyed
 * by a scalar word or by text: open addressing with linear probing and backward-shift deletion.
 *
 * A map arrives from the evaluator unindexed (`cap == 0`, `slots` holding
 * `count` entries in key order). The first operation that needs lookup builds
 * the table in the region's arena; every later growth rebuilds it there.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h), Layer 1 (pudu_vm_arena.h, pudu_vm_value.h).
 */

#ifndef PUDU_VM_MAP_H
#define PUDU_VM_MAP_H

#include "pudu_vm_arena.h"
#include "pudu_vm_value.h"

typedef struct {
  pudu_val_t key;
  pudu_val_t val;
} pudu_map_slot_t;

struct pudu_map {
  uint32_t         cap;
  uint32_t         count;
  pudu_map_slot_t *slots;
  uint8_t         *used; /* 0 for a free slot, else a mark from its key's hash */
};

enum { PUDU_MAP_MIN_CAP = 16U };

static inline uint64_t pudu_map_mix(uint64_t z) {
  z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9ULL;
  z = (z ^ (z >> 27)) * 0x94D049BB133111EBULL;
  return z ^ (z >> 31);
}

/* The hash starts from where the map stands, so which keys collide is not
   something the text of a key can choose. */
static inline uint64_t pudu_map_hash(const struct pudu_map *m, const pudu_val_t *key) {
  uint64_t z = (uint64_t)(uintptr_t)m + 0x9E3779B97F4A7C15ULL;
  if (key->kind != PUDU_VAL_STR) return pudu_map_mix(z ^ (uint64_t)key->as.i);
  const uint8_t *at = key->as.bytes;
  uint32_t left = key->len;
  z ^= (uint64_t)left << 32;
  for (; left >= 8U; left -= 8U, at += 8) {
    uint64_t word;
    memcpy(&word, at, 8);
    z = pudu_map_mix(z ^ word) + 0x9E3779B97F4A7C15ULL;
  }
  uint64_t tail = 0;
  if (left > 0U) memcpy(&tail, at, left);
  return pudu_map_mix(z ^ tail);
}

static inline uint8_t pudu_map_mark(uint64_t hash) {
  return (uint8_t)((hash >> 57) | 0x80U);
}

/* The keys of one map are all of one kind. */
static inline int pudu_map_same(const pudu_val_t *a, const pudu_val_t *b) {
  if (a->kind != PUDU_VAL_STR) return a->as.i == b->as.i;
  return a->len == b->len && (a->len == 0U || memcmp(a->as.bytes, b->as.bytes, a->len) == 0);
}

static inline void pudu_map_place(const struct pudu_map *m, pudu_map_slot_t *slots, uint8_t *used, uint32_t cap,
                                  pudu_val_t key, pudu_val_t val) {
  uint32_t mask = cap - 1U;
  uint64_t hash = pudu_map_hash(m, &key);
  uint32_t i = (uint32_t)hash & mask;
  while (used[i]) i = (i + 1U) & mask;
  used[i] = pudu_map_mark(hash);
  slots[i].key = key;
  slots[i].val = val;
}

/* Makes the table hold `need` entries below a 70% load, rebuilding it in the
   arena when it is unindexed or too small. */
static inline pudu_vm_fault_t pudu_map_reserve(pudu_arena_t *arena, struct pudu_map *m, uint32_t need) {
  if (m->cap != 0U && (uint64_t)need * 10U <= (uint64_t)m->cap * 7U) return PUDU_VM_OK;
  uint64_t cap = PUDU_MAP_MIN_CAP;
  while (cap * 7U < (uint64_t)need * 10U) cap <<= 1U;
  if (cap > 0x40000000ULL) return PUDU_VM_OOM;
  pudu_map_slot_t *slots = (pudu_map_slot_t *)pudu_arena_alloc(arena, (size_t)cap * sizeof(pudu_map_slot_t));
  uint8_t *used = (uint8_t *)pudu_arena_alloc(arena, (size_t)cap);
  if (PUDU_UNLIKELY(!slots || !used)) return PUDU_VM_OOM;
  memset(used, 0, (size_t)cap);
  if (m->cap == 0U) {
    for (uint32_t i = 0; i < m->count; i++) pudu_map_place(m, slots, used, (uint32_t)cap, m->slots[i].key, m->slots[i].val);
  } else {
    for (uint32_t i = 0; i < m->cap; i++) {
      if (m->used[i]) pudu_map_place(m, slots, used, (uint32_t)cap, m->slots[i].key, m->slots[i].val);
    }
  }
  m->cap = (uint32_t)cap;
  m->slots = slots;
  m->used = used;
  return PUDU_VM_OK;
}

/* The slot holding `key`, or NULL. The map must be indexed. */
static inline pudu_map_slot_t *pudu_map_find(const struct pudu_map *m, const pudu_val_t *key) {
  uint32_t mask = m->cap - 1U;
  uint64_t hash = pudu_map_hash(m, key);
  uint8_t mark = pudu_map_mark(hash);
  uint32_t i = (uint32_t)hash & mask;
  while (m->used[i]) {
    if (m->used[i] == mark && pudu_map_same(&m->slots[i].key, key)) return &m->slots[i];
    i = (i + 1U) & mask;
  }
  return NULL;
}

static inline pudu_vm_fault_t pudu_map_lookup(pudu_arena_t *arena, struct pudu_map *m, const pudu_val_t *key,
                                              pudu_map_slot_t **out) {
  *out = NULL;
  if (m->count == 0U) return PUDU_VM_OK;
  pudu_vm_fault_t st = pudu_map_reserve(arena, m, m->count);
  if (PUDU_UNLIKELY(st != PUDU_VM_OK)) return st;
  *out = pudu_map_find(m, key);
  return PUDU_VM_OK;
}

static inline pudu_vm_fault_t pudu_map_insert(pudu_arena_t *arena, struct pudu_map *m, const pudu_val_t *key, pudu_val_t val) {
  pudu_vm_fault_t st = pudu_map_reserve(arena, m, m->count + 1U);
  if (PUDU_UNLIKELY(st != PUDU_VM_OK)) return st;
  pudu_map_slot_t *found = pudu_map_find(m, key);
  if (found) { found->val = val; return PUDU_VM_OK; }
  pudu_map_place(m, m->slots, m->used, m->cap, *key, val);
  m->count++;
  return PUDU_VM_OK;
}

static inline pudu_vm_fault_t pudu_map_remove(pudu_arena_t *arena, struct pudu_map *m, const pudu_val_t *key) {
  if (m->count == 0U) return PUDU_VM_OK;
  pudu_vm_fault_t st = pudu_map_reserve(arena, m, m->count);
  if (PUDU_UNLIKELY(st != PUDU_VM_OK)) return st;
  pudu_map_slot_t *found = pudu_map_find(m, key);
  if (!found) return PUDU_VM_OK;
  uint32_t mask = m->cap - 1U;
  uint32_t hole = (uint32_t)(found - m->slots);
  uint32_t j = hole;
  for (;;) {
    j = (j + 1U) & mask;
    if (!m->used[j]) break;
    uint32_t home = (uint32_t)pudu_map_hash(m, &m->slots[j].key) & mask;
    /* The entry at j may fill the hole when its home is not cyclically inside (hole, j]. */
    int movable = (hole <= j) ? (home <= hole || home > j) : (home <= hole && home > j);
    if (movable) {
      m->slots[hole] = m->slots[j];
      m->used[hole] = m->used[j];
      hole = j;
    }
  }
  m->used[hole] = 0U;
  m->count--;
  return PUDU_VM_OK;
}

#endif /* PUDU_VM_MAP_H */
