/*
 * Layer 4: pudu_vm_str.c — SWAR ASCII case-folding and RFC 3986 percent-encoding.
 *
 * All functions follow the zero-copy fast-path contract:
 *   - Returns -1 when the input is already in canonical form (no copy needed).
 *   - Returns -2 when non-ASCII bytes require full Unicode handling by caller.
 *   - Otherwise writes transformed UTF-8 bytes into `dst` and returns length.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h), Layer 2 (pudu_vm_ops.h).
 */

#include "pudu_vm_isa.h"
#include "pudu_vm_ops.h"
#include <string.h>

static const char pudu_url_hex[16] = "0123456789ABCDEF";

/* RFC 3986 unreserved byte table: ALPHA / DIGIT / "-" / "." / "_" / "~". */
static const uint8_t pudu_url_unreserved[256] = {
  /* 0x00..0x1F */ 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
  /* 0x20..0x2F */ 0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,0, /* - . */
  /* 0x30..0x3F */ 1,1,1,1,1,1,1,1,1,1,0,0,0,0,0,0, /* 0-9 */
  /* 0x40..0x4F */ 0,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1, /* A-O */
  /* 0x50..0x5F */ 1,1,1,1,1,1,1,1,1,1,1,0,0,0,0,1, /* P-Z _ */
  /* 0x60..0x6F */ 0,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1, /* a-o */
  /* 0x70..0x7F */ 1,1,1,1,1,1,1,1,1,1,1,0,0,0,1,0, /* p-z ~ */
  /* 0x80..0xFF (128 zeros) */
  0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
  0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
  0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
  0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
};

/* Returns -1 if all bytes are unreserved; otherwise writes %XX into dst
 * (caller ensures dst_cap >= src_len * 3) and returns written byte length. */
int64_t pudu_vm_url_encode(
    const uint8_t * restrict src,
    int64_t src_len,
    uint8_t * restrict dst,
    int64_t dst_cap)
{
  if (src_len <= 0) return -1;
  size_t len = (size_t)src_len;
  size_t i = 0;

  while (i < len && pudu_url_unreserved[src[i]]) i++;
  if (i == len) return -1;
  if (PUDU_UNLIKELY(!dst || dst_cap < src_len * 3)) return -2;

  size_t out = 0;
  if (i > 0) {
    memcpy(dst, src, i);
    out = i;
  }

  for (; i < len; i++) {
    uint8_t c = src[i];
    if (pudu_url_unreserved[c]) {
      dst[out++] = c;
    } else {
      dst[out++] = '%';
      dst[out++] = (uint8_t)pudu_url_hex[c >> 4];
      dst[out++] = (uint8_t)pudu_url_hex[c & 0x0F];
    }
  }
  return (int64_t)out;
}

/* ASCII-only lowercase with zero-copy fast path (-1) and non-ASCII bailout (-2). */
int64_t pudu_vm_ascii_lower(
    const uint8_t * restrict src,
    int64_t src_len,
    uint8_t * restrict dst,
    int64_t dst_cap)
{
  if (src_len <= 0) return -1;
  size_t len = (size_t)src_len;
  size_t i = 0;
  int changed = 0;

  /* Verify pure ASCII 8 bytes at a time before transforming. */
  while (i + 8 <= len) {
    uint64_t w = pudu_load_u64(src + i);
    if (PUDU_UNLIKELY(w & 0x8080808080808080ULL)) return -2;
    i += 8;
  }
  for (; i < len; i++) {
    if (PUDU_UNLIKELY(src[i] & 0x80U)) return -2;
  }

  for (i = 0; i < len; i++) {
    uint8_t c = src[i];
    if (c >= 'A' && c <= 'Z') { changed = 1; break; }
  }
  if (!changed) return -1;
  if (PUDU_UNLIKELY(!dst || dst_cap < src_len)) return -2;

  if (i > 0) memcpy(dst, src, i);
  for (; i < len; i++) {
    uint8_t c = src[i];
    dst[i] = (c >= 'A' && c <= 'Z') ? (uint8_t)(c + 32U) : c;
  }
  return src_len;
}

/* ASCII-only uppercase with zero-copy fast path (-1) and non-ASCII bailout (-2). */
int64_t pudu_vm_ascii_upper(
    const uint8_t * restrict src,
    int64_t src_len,
    uint8_t * restrict dst,
    int64_t dst_cap)
{
  if (src_len <= 0) return -1;
  size_t len = (size_t)src_len;
  size_t i = 0;
  int changed = 0;

  while (i + 8 <= len) {
    uint64_t w = pudu_load_u64(src + i);
    if (PUDU_UNLIKELY(w & 0x8080808080808080ULL)) return -2;
    i += 8;
  }
  for (; i < len; i++) {
    if (PUDU_UNLIKELY(src[i] & 0x80U)) return -2;
  }

  for (i = 0; i < len; i++) {
    uint8_t c = src[i];
    if (c >= 'a' && c <= 'z') { changed = 1; break; }
  }
  if (!changed) return -1;
  if (PUDU_UNLIKELY(!dst || dst_cap < src_len)) return -2;

  if (i > 0) memcpy(dst, src, i);
  for (; i < len; i++) {
    uint8_t c = src[i];
    dst[i] = (c >= 'a' && c <= 'z') ? (uint8_t)(c - 32U) : c;
  }
  return src_len;
}

/* Fast byte-sequence search using memchr anchor + memcmp verification.
 * Returns 0 for empty needle, -1 when absent, else 0-based byte offset. */
int64_t pudu_vm_memfind(
    const uint8_t * restrict hay,
    int64_t hay_len,
    const uint8_t * restrict needle,
    int64_t needle_len)
{
  if (needle_len <= 0) return 0;
  if (hay_len < needle_len || !hay || !needle) return -1;
  size_t hlen = (size_t)hay_len;
  size_t nlen = (size_t)needle_len;
  uint8_t first = needle[0];
  if (nlen == 1) {
    const uint8_t *hit = (const uint8_t *)memchr(hay, first, hlen);
    return hit ? (int64_t)(hit - hay) : -1;
  }
  const uint8_t *cur = hay;
  const uint8_t *limit = hay + (hlen - nlen) + 1;
  while (cur < limit) {
    const uint8_t *hit = (const uint8_t *)memchr(cur, first, (size_t)(limit - cur));
    if (!hit) return -1;
    if (memcmp(hit + 1, needle + 1, nlen - 1) == 0) {
      return (int64_t)(hit - hay);
    }
    cur = hit + 1;
  }
  return -1;
}
