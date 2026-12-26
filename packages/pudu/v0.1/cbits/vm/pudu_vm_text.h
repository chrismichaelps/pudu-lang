/*
 * Layer 2: pudu_vm_text.h — scalars written as text into the arena, whole
 * numbers read back from it, and the number of characters in UTF-8 text.
 *
 * Dependencies: Layer 1 (pudu_vm_arena.h, pudu_vm_value.h).
 */

#ifndef PUDU_VM_TEXT_H
#define PUDU_VM_TEXT_H

#include "pudu_vm_arena.h"
#include "pudu_vm_value.h"

/* The longest 64-bit integer: twenty digits, or nineteen and a sign. */
#define PUDU_INT_TEXT_MAX 20U

/* Writes a code point as UTF-8 ending at `at`, answering where it begins. A
   word that is no character is written as the replacement character. */
static inline size_t pudu_character_text(uint8_t *text, size_t at, uint32_t code) {
  if (code > 0x10FFFFU || (code >= 0xD800U && code <= 0xDFFFU)) code = 0xFFFDU;
  if (code < 0x80U) { text[--at] = (uint8_t)code; return at; }
  uint32_t lead = 0x3FU, mark = 0x80U;
  do {
    text[--at] = (uint8_t)(0x80U | (code & 0x3FU));
    code >>= 6;
    lead >>= 1;
    mark = 0x80U | (mark >> 1);
  } while (code > lead);
  text[--at] = (uint8_t)(mark | code);
  return at;
}

/* Writes a scalar's text to the end of `text`, answering where it begins. */
static inline size_t pudu_scalar_text(uint8_t text[PUDU_INT_TEXT_MAX], int64_t word, uint32_t form) {
  size_t at = PUDU_INT_TEXT_MAX;
  if (form == PUDU_TEXT_BOOL) {
    const char *name = word != 0 ? "true" : "false";
    size_t n = word != 0 ? 4U : 5U;
    at -= n;
    memcpy(text + at, name, n);
  } else if (form == PUDU_TEXT_CHARACTER) {
    at = pudu_character_text(text, at, (uint32_t)word);
  } else {
    int negative = form == PUDU_TEXT_SIGNED && word < 0;
    uint64_t rest = negative ? 0U - (uint64_t)word : (uint64_t)word;
    do { text[--at] = (uint8_t)('0' + rest % 10U); rest /= 10U; } while (rest != 0U);
    if (negative) text[--at] = '-';
  }
  return at;
}

static inline pudu_vm_fault_t pudu_val_text_of(pudu_arena_t *arena, int64_t word, uint32_t form, pudu_val_t *out) {
  uint8_t text[PUDU_INT_TEXT_MAX];
  size_t at = pudu_scalar_text(text, word, form), len = sizeof text - at;
  uint8_t *bytes = pudu_arena_bytes(arena, len);
  if (PUDU_UNLIKELY(!bytes)) return PUDU_VM_OOM;
  memcpy(bytes, text + at, len);
  *out = pudu_val_str(bytes, (uint32_t)len);
  return PUDU_VM_OK;
}

/* `left` with `len` bytes after it. A left string that ends at the arena's top
   grows in place; the bytes written lie past the end of every other string. */
static inline pudu_vm_fault_t pudu_val_append(
    pudu_arena_t *arena, pudu_val_t left, const uint8_t *right, uint32_t len, pudu_val_t *out) {
  uint64_t total = (uint64_t)left.len + (uint64_t)len;
  if (PUDU_UNLIKELY(total > UINT32_MAX)) return PUDU_VM_OOM;
  if (left.len > 0U && pudu_arena_extend(arena, left.as.bytes + left.len, right, len)) {
    *out = pudu_val_str(left.as.bytes, (uint32_t)total);
    return PUDU_VM_OK;
  }
  uint8_t *joined = pudu_arena_bytes(arena, (size_t)total);
  if (PUDU_UNLIKELY(!joined)) return PUDU_VM_OOM;
  if (left.len > 0U) memcpy(joined, left.as.bytes, left.len);
  if (len > 0U) memcpy(joined + left.len, right, len);
  *out = pudu_val_str(joined, (uint32_t)total);
  return PUDU_VM_OK;
}

/* An optional sign and one or more digits as an Option: none when anything
   else stands there or the number does not fit. */
static inline pudu_val_t pudu_val_whole(const uint8_t *bytes, uint32_t len) {
  pudu_val_t v;
  v.kind = PUDU_VAL_VARIANT;
  v.len  = 0U;
  v.as.i = 0;
  uint32_t i = 0;
  int negative = len > 0U && bytes[0] == '-';
  if (len > 0U && (bytes[0] == '-' || bytes[0] == '+')) i = 1U;
  if (i == len) return v;
  uint64_t limit = (uint64_t)INT64_MAX + (negative ? 1U : 0U), total = 0;
  for (; i < len; i++) {
    uint64_t digit = (uint64_t)bytes[i] - (uint64_t)'0';
    if (digit > 9U || total > (limit - digit) / 10U) return v;
    total = total * 10U + digit;
  }
  v.len  = 1U;
  v.as.i = (int64_t)(negative ? 0U - total : total);
  return v;
}

/* Every byte of UTF-8 text but a continuation begins a character. */
static inline int64_t pudu_text_scan(const uint8_t *bytes, uint32_t len) {
  int64_t count = 0;
  for (uint32_t i = 0; i < len; i++) count += (bytes[i] & 0xC0U) != 0x80U;
  return count;
}

/* The characters in a text. Long texts are counted once while the arena
   remembers them, so a loop may test its index against the length. */
static inline int64_t pudu_text_scalars(pudu_arena_t *arena, const uint8_t *bytes, uint32_t len) {
  if (len < PUDU_COUNTED_MIN) return pudu_text_scan(bytes, len);
  for (uint32_t i = 0; i < PUDU_COUNTED_TEXTS; i++)
    if (arena->counted[i].bytes == bytes && arena->counted[i].len == len) return arena->counted[i].scalars;
  pudu_counted_t *slot = &arena->counted[arena->counted_next];
  arena->counted_next = (arena->counted_next + 1U) % PUDU_COUNTED_TEXTS;
  slot->bytes = bytes;
  slot->len = len;
  slot->scalars = pudu_text_scan(bytes, len);
  return slot->scalars;
}

#endif
