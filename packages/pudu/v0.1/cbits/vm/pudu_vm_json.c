/*
 * Layer 4: pudu_vm_json.c — SWAR 64-bit word-at-a-time JSON string escaper.
 *
 * Scans 8 UTF-8 bytes per cycle for control chars (< 0x20), `"`, and `\`.
 * Fast path: returns -1 if input needs no escaping (ZERO copy, ZERO alloc).
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h), Layer 2 (pudu_vm_ops.h).
 */

#include "pudu_vm_isa.h"
#include "pudu_vm_ops.h"
#include <string.h>

static const char pudu_hex_digits[16] = "0123456789abcdef";

static inline uint64_t swar_has_json_special(uint64_t w) {
  return pudu_swar_has_ctrl(w)
       | pudu_swar_has_byte(w, '"')
       | pudu_swar_has_byte(w, '\\');
}

/* Returns -1 if input needs no escaping; otherwise writes escaped UTF-8 into
 * `dst` (caller ensures `dst_cap >= src_len * 6`) and returns written byte length. */
int64_t pudu_vm_json_escape(
    const uint8_t * restrict src,
    int64_t src_len,
    uint8_t * restrict dst,
    int64_t dst_cap)
{
  if (src_len <= 0) return -1;
  size_t len = (size_t)src_len;
  size_t i = 0;

  while (i + 8 <= len) {
    uint64_t w = pudu_load_u64(src + i);
    if (PUDU_UNLIKELY(swar_has_json_special(w))) break;
    i += 8;
  }
  while (i < len) {
    uint8_t c = src[i];
    if (PUDU_UNLIKELY(c < 0x20 || c == '"' || c == '\\')) break;
    i++;
  }
  if (i == len) return -1;

  if (PUDU_UNLIKELY(!dst || dst_cap <= 0 || dst_cap < src_len)) return -2;
  size_t cap = (size_t)dst_cap;

  size_t out = 0;
  if (i > 0) {
    if (PUDU_UNLIKELY(i > cap)) return -2;
    memcpy(dst, src, i);
    out = i;
  }

  size_t run_start = i;
  while (i < len) {
    while (i + 8 <= len) {
      uint64_t w = pudu_load_u64(src + i);
      if (swar_has_json_special(w)) break;
      i += 8;
    }
    while (i < len) {
      uint8_t c = src[i];
      if (c >= 0x20 && c != '"' && c != '\\') {
        i++;
        continue;
      }
      if (i > run_start) {
        size_t chunk = i - run_start;
        if (PUDU_UNLIKELY(chunk > cap - out)) return -2;
        memcpy(dst + out, src + run_start, chunk);
        out += chunk;
      }
      switch (c) {
        case '\b': if (PUDU_UNLIKELY(2U > cap - out)) return -2; dst[out++] = '\\'; dst[out++] = 'b';  break;
        case '\f': if (PUDU_UNLIKELY(2U > cap - out)) return -2; dst[out++] = '\\'; dst[out++] = 'f';  break;
        case '\n': if (PUDU_UNLIKELY(2U > cap - out)) return -2; dst[out++] = '\\'; dst[out++] = 'n';  break;
        case '\r': if (PUDU_UNLIKELY(2U > cap - out)) return -2; dst[out++] = '\\'; dst[out++] = 'r';  break;
        case '\t': if (PUDU_UNLIKELY(2U > cap - out)) return -2; dst[out++] = '\\'; dst[out++] = 't';  break;
        case '"':  if (PUDU_UNLIKELY(2U > cap - out)) return -2; dst[out++] = '\\'; dst[out++] = '"';  break;
        case '\\': if (PUDU_UNLIKELY(2U > cap - out)) return -2; dst[out++] = '\\'; dst[out++] = '\\'; break;
        default:
          if (PUDU_UNLIKELY(6U > cap - out)) return -2;
          dst[out++] = '\\';
          dst[out++] = 'u';
          dst[out++] = '0';
          dst[out++] = '0';
          dst[out++] = (uint8_t)pudu_hex_digits[c >> 4];
          dst[out++] = (uint8_t)pudu_hex_digits[c & 0x0F];
          break;
      }
      i++;
      run_start = i;
      break;
    }
  }

  if (i > run_start) {
    size_t chunk = i - run_start;
    if (PUDU_UNLIKELY(chunk > cap - out)) return -2;
    memcpy(dst + out, src + run_start, chunk);
    out += chunk;
  }

  return (int64_t)out;
}
