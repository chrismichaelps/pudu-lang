/*
 * Layer 4: pudu_vm_html.c — SWAR 64-bit word-at-a-time HTML escaper.
 *
 * Scans 8 UTF-8 bytes per cycle for `&`, `<`, `>`, `"`, `'`.
 * Fast path: if no byte in `src[0..src_len)` needs escaping, returns -1 so
 * callers reuse the original string with ZERO copy and ZERO allocation.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h), Layer 2 (pudu_vm_ops.h).
 */

#include "pudu_vm_isa.h"
#include "pudu_vm_ops.h"
#include <string.h>

static inline uint64_t swar_has_html_special(uint64_t w) {
  return pudu_swar_has_byte(w, '&')
       | pudu_swar_has_byte(w, '<')
       | pudu_swar_has_byte(w, '>')
       | pudu_swar_has_byte(w, '"')
       | pudu_swar_has_byte(w, '\'');
}

/* Returns -1 if input needs no escaping, otherwise writes escaped UTF-8 into
 * `dst` (caller ensures `dst_cap >= src_len * 6`) and returns written byte length. */
int64_t pudu_vm_html_escape(
    const uint8_t * restrict src,
    int64_t src_len,
    uint8_t * restrict dst,
    int64_t dst_cap)
{
  if (src_len <= 0) return -1;
  size_t len = (size_t)src_len;
  size_t i = 0;

  /* Fast SWAR scan: skip clean 8-byte chunks until first special char. */
  while (i + 8 <= len) {
    uint64_t w = pudu_load_u64(src + i);
    if (PUDU_UNLIKELY(swar_has_html_special(w))) break;
    i += 8;
  }
  while (i < len) {
    uint8_t c = src[i];
    if (PUDU_UNLIKELY(c == '&' || c == '<' || c == '>' || c == '"' || c == '\'')) break;
    i++;
  }
  if (i == len) return -1; /* Clean input — zero-copy fast path! */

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
    /* Advance clean run 8 bytes at a time when possible. */
    while (i + 8 <= len) {
      uint64_t w = pudu_load_u64(src + i);
      if (swar_has_html_special(w)) break;
      i += 8;
    }
    while (i < len) {
      uint8_t c = src[i];
      const char *ent = NULL;
      size_t ent_len = 0;
      switch (c) {
        case '&':  ent = "&amp;";  ent_len = 5; break;
        case '<':  ent = "&lt;";   ent_len = 4; break;
        case '>':  ent = "&gt;";   ent_len = 4; break;
        case '"':  ent = "&quot;"; ent_len = 6; break;
        case '\'': ent = "&#39;";  ent_len = 5; break;
        default:   i++; continue;
      }
      if (i > run_start) {
        size_t chunk = i - run_start;
        if (PUDU_UNLIKELY(chunk > cap - out)) return -2;
        memcpy(dst + out, src + run_start, chunk);
        out += chunk;
      }
      if (PUDU_UNLIKELY(ent_len > cap - out)) return -2;
      memcpy(dst + out, ent, ent_len);
      out += ent_len;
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
