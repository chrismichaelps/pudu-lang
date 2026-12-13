/*
 * Layer 4: pudu_vm_http.c — Single-pass zero-copy RFC 9110 HTTP/1.1 header parser.
 *
 * Matches `Pudu.Eval.HttpHeaders.pairs` semantics byte-for-byte:
 *   - Detects `\r\n` vs `\n` line endings
 *   - Skips the request/status line (line 0)
 *   - Ignores empty lines and trailing empty line
 *   - Rejects obs-fold (leading ' ' or '\t'), embedded CR/LF, missing ':',
 *     and invalid RFC 9110 header name tokens
 *   - Trims leading/trailing ASCII whitespace from header values
 *   - Writes (name_off, name_len, val_off, val_len) int32 quads into `out_quads`
 *   - Returns pair count (> 0), or 0 if empty/malformed/overflowed
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#include "pudu_vm_isa.h"
#include <string.h>

/* RFC 9110 tchar lookup table (1 = valid header name byte, 0 = invalid). */
static const uint8_t pudu_http_tchar[256] = {
  /* 0x00..0x1F */ 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
  /* 0x20..0x2F */ 0,1,0,1,1,1,1,1,0,0,1,1,0,1,1,0, /* ! # $ % & ' * + - . */
  /* 0x30..0x3F */ 1,1,1,1,1,1,1,1,1,1,0,0,0,0,0,0, /* 0-9 */
  /* 0x40..0x4F */ 0,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1, /* A-O */
  /* 0x50..0x5F */ 1,1,1,1,1,1,1,1,1,1,1,0,0,0,1,1, /* P-Z ^ _ */
  /* 0x60..0x6F */ 1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1, /* ` a-o */
  /* 0x70..0x7F */ 1,1,1,1,1,1,1,1,1,1,1,0,1,0,1,0, /* p-z | ~ */
  /* 0x80..0xFF (128 zeros) */
  0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
  0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
  0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
  0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
};

static inline int pudu_is_ascii_space(uint8_t c) {
  return c == ' ' || c == '\t' || c == '\v' || c == '\f' || c == '\r' || c == '\n';
}

int32_t pudu_vm_http_parse_headers(
    const uint8_t * restrict src,
    int64_t src_len,
    int32_t * restrict out_quads,
    int32_t max_pairs)
{
  if (src_len <= 0 || max_pairs <= 0 || !src || !out_quads) return 0;
  size_t len = (size_t)src_len;

  /* Detect whether "\r\n" appears anywhere in head. */
  int use_crlf = 0;
  for (size_t i = 0; i + 1 < len; i++) {
    if (src[i] == '\r' && src[i + 1] == '\n') { use_crlf = 1; break; }
  }

  /* Skip line 0 (request or status line). */
  size_t pos = 0;
  if (use_crlf) {
    while (pos + 1 < len && !(src[pos] == '\r' && src[pos + 1] == '\n')) pos++;
    if (pos + 1 >= len) return 0;
    pos += 2;
  } else {
    while (pos < len && src[pos] != '\n') pos++;
    if (pos >= len) return 0;
    pos += 1;
  }

  int32_t count = 0;
  while (pos < len) {
    size_t line_start = pos;
    size_t line_end = pos;
    if (use_crlf) {
      while (line_end + 1 < len && !(src[line_end] == '\r' && src[line_end + 1] == '\n')) line_end++;
      if (line_end + 1 < len && src[line_end] == '\r' && src[line_end + 1] == '\n') {
        pos = line_end + 2;
      } else {
        line_end = len;
        pos = len;
      }
    } else {
      while (line_end < len && src[line_end] != '\n') line_end++;
      pos = (line_end < len) ? (line_end + 1) : len;
    }

    if (line_start == line_end) continue; /* Empty line skipped */

    uint8_t first = src[line_start];
    if (PUDU_UNLIKELY(first == ' ' || first == '\t')) return 0; /* Reject obs-fold */

    /* Scan header name up to ':', validating RFC 9110 tchar in the same pass. */
    size_t colon = line_start;
    while (colon < line_end && src[colon] != ':') {
      if (PUDU_UNLIKELY(!pudu_http_tchar[src[colon]])) return 0;
      colon++;
    }
    if (PUDU_UNLIKELY(colon == line_start || colon >= line_end)) return 0;

    /* Check for embedded CR/LF in value and trim ASCII whitespace. */
    size_t val_start = colon + 1;
    size_t val_end = line_end;
    for (size_t k = val_start; k < val_end; k++) {
      uint8_t c = src[k];
      if (PUDU_UNLIKELY(c == '\r' || c == '\n' || c >= 0x80)) {
        /* Reject CR/LF; defer non-ASCII whitespace to Haskell fallback for exact parity. */
        if (c == '\r' || c == '\n') return 0;
      }
    }
    while (val_start < val_end && pudu_is_ascii_space(src[val_start])) val_start++;
    while (val_end > val_start && pudu_is_ascii_space(src[val_end - 1])) val_end--;
    /* If trimmed boundary has non-ASCII UTF-8 lead byte, defer to Haskell fallback. */
    if (val_start < val_end && (src[val_start] >= 0x80 || src[val_end - 1] >= 0x80)) return 0;

    if (PUDU_UNLIKELY(count >= max_pairs)) return 0;
    int32_t *q = out_quads + (size_t)count * 4U;
    q[0] = (int32_t)line_start;
    q[1] = (int32_t)(colon - line_start);
    q[2] = (int32_t)val_start;
    q[3] = (int32_t)(val_end - val_start);
    count++;
  }

  return count;
}
