/*
 * Layer 4: pudu_vm_checksum.c — Table-driven C11 checksum kernels for
 * CRC32-IEEE, CRC32-Castagnoli, CRC64-ECMA, FNV1a-32, and FNV1a-64.
 *
 * Dispatched through the ChecksumKind factory code (0..4) matching
 * `Pudu.Eval.Checksum.ChecksumKind`.
 *
 * Dependencies: Layer 0 (pudu_vm_isa.h).
 */

#include "pudu_vm_isa.h"

#if defined(_WIN32)
#include <windows.h>
#else
#include <pthread.h>
#endif

typedef enum {
  PUDU_CK_CRC32_IEEE       = 0,
  PUDU_CK_CRC32_CASTAGNOLI = 1,
  PUDU_CK_CRC64_ECMA       = 2,
  PUDU_CK_FNV1A_32         = 3,
  PUDU_CK_FNV1A_64         = 4
} pudu_checksum_kind_t;

static uint32_t crc32_ieee_table[256];
static uint32_t crc32_cast_table[256];
static uint64_t crc64_ecma_table[256];

static void build_crc_tables(void) {
  for (uint32_t i = 0; i < 256U; i++) {
    uint32_t c1 = i;
    uint32_t c2 = i;
    uint64_t c64 = (uint64_t)i;
    for (int b = 0; b < 8; b++) {
      c1  = (c1  & 1U)   ? ((c1  >> 1) ^ 0xedb88320U)          : (c1  >> 1);
      c2  = (c2  & 1U)   ? ((c2  >> 1) ^ 0x82f63b78U)          : (c2  >> 1);
      c64 = (c64 & 1ULL) ? ((c64 >> 1) ^ 0xc96c5795d7870f42ULL) : (c64 >> 1);
    }
    crc32_ieee_table[i] = c1;
    crc32_cast_table[i] = c2;
    crc64_ecma_table[i] = c64;
  }
}

#if defined(_WIN32)
static INIT_ONCE crc_tables_once = INIT_ONCE_STATIC_INIT;
static BOOL CALLBACK init_crc_tables_win(PINIT_ONCE once, PVOID param, PVOID *ctx) {
  (void)once; (void)param; (void)ctx;
  build_crc_tables();
  return TRUE;
}
static inline void init_crc_tables(void) {
  InitOnceExecuteOnce(&crc_tables_once, init_crc_tables_win, NULL, NULL);
}
#else
static pthread_once_t crc_tables_once = PTHREAD_ONCE_INIT;
static inline void init_crc_tables(void) {
  pthread_once(&crc_tables_once, build_crc_tables);
}
#endif

uint64_t pudu_vm_checksum_update(
    int32_t kind,
    uint64_t previous,
    const uint8_t * restrict data,
    int64_t len)
{
  if (len <= 0 || !data) return previous;
  size_t n = (size_t)len;

  switch ((pudu_checksum_kind_t)kind) {
    case PUDU_CK_CRC32_IEEE: {
      init_crc_tables();
      uint32_t crc = (uint32_t)previous ^ 0xffffffffU;
      for (size_t i = 0; i < n; i++) {
        crc = crc32_ieee_table[(crc ^ data[i]) & 0xffU] ^ (crc >> 8);
      }
      return (uint64_t)(crc ^ 0xffffffffU);
    }
    case PUDU_CK_CRC32_CASTAGNOLI: {
      init_crc_tables();
      uint32_t crc = (uint32_t)previous ^ 0xffffffffU;
      for (size_t i = 0; i < n; i++) {
        crc = crc32_cast_table[(crc ^ data[i]) & 0xffU] ^ (crc >> 8);
      }
      return (uint64_t)(crc ^ 0xffffffffU);
    }
    case PUDU_CK_CRC64_ECMA: {
      init_crc_tables();
      uint64_t crc = previous ^ 0xffffffffffffffffULL;
      for (size_t i = 0; i < n; i++) {
        crc = crc64_ecma_table[(crc ^ data[i]) & 0xffU] ^ (crc >> 8);
      }
      return crc ^ 0xffffffffffffffffULL;
    }
    case PUDU_CK_FNV1A_32: {
      uint32_t st = (uint32_t)previous;
      for (size_t i = 0; i < n; i++) {
        st = (st ^ (uint32_t)data[i]) * 0x01000193U;
      }
      return (uint64_t)st;
    }
    case PUDU_CK_FNV1A_64: {
      uint64_t st = previous;
      for (size_t i = 0; i < n; i++) {
        st = (st ^ (uint64_t)data[i]) * 0x100000001b3ULL;
      }
      return st;
    }
    default:
      return previous;
  }
}
