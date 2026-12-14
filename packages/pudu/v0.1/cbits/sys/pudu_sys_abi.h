/* Target C ABI layout queries, thread-local errno access, raw native pointer
 * operations, and volatile MMIO primitives for Pudu Systems API. */

#ifndef PUDU_SYS_ABI_H
#define PUDU_SYS_ABI_H

#include <errno.h>
#include <limits.h>
#include <stdalign.h>
#include <stdatomic.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#include "pudu_sys_constants.h"

/* Thread-local errno access and host error code table. */
static int32_t pudu_sys_errno_get(void) {
  return (int32_t)errno;
}

static void pudu_sys_errno_set(int32_t code) {
  errno = (int)code;
}

/* Thread-local buffer for strerror so returned text stays valid across FFI copy. */
static _Thread_local char pudu_sys_errbuf[256];

static int32_t pudu_sys_strerror(int32_t code, const char **out_text) {
  if (!out_text) return -1;
#if defined(_WIN32)
  if (strerror_s(pudu_sys_errbuf, sizeof(pudu_sys_errbuf), (int)code) != 0) {
    pudu_sys_errbuf[0] = '\0';
    *out_text = pudu_sys_errbuf;
    return -1;
  }
#elif defined(_GNU_SOURCE) && defined(__GLIBC__)
  char *msg = strerror_r((int)code, pudu_sys_errbuf, sizeof(pudu_sys_errbuf));
  if (msg != pudu_sys_errbuf) {
    strncpy(pudu_sys_errbuf, msg, sizeof(pudu_sys_errbuf) - 1);
    pudu_sys_errbuf[sizeof(pudu_sys_errbuf) - 1] = '\0';
  }
#else
  if (strerror_r((int)code, pudu_sys_errbuf, sizeof(pudu_sys_errbuf)) != 0) {
    pudu_sys_errbuf[0] = '\0';
    *out_text = pudu_sys_errbuf;
    return -1;
  }
#endif
  *out_text = pudu_sys_errbuf;
  return 0;
}

/* Raw native pointer reads and writes. Addresses are carried as uint64_t and
 * converted through uintptr_t so pointer width is preserved on all targets. */
static uint8_t pudu_sys_ptr_read_u8(uint64_t addr) {
  if (addr == 0) { errno = EFAULT; return 0; }
  return *(const uint8_t *)(uintptr_t)addr;
}

static uint16_t pudu_sys_ptr_read_u16(uint64_t addr) {
  if (addr == 0) { errno = EFAULT; return 0; }
  uint16_t v;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

static uint32_t pudu_sys_ptr_read_u32(uint64_t addr) {
  if (addr == 0) { errno = EFAULT; return 0; }
  uint32_t v;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

static uint64_t pudu_sys_ptr_read_u64(uint64_t addr) {
  if (addr == 0) { errno = EFAULT; return 0; }
  uint64_t v;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

static int64_t pudu_sys_ptr_read_i64(uint64_t addr) {
  if (addr == 0) { errno = EFAULT; return 0; }
  int64_t v;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

static double pudu_sys_ptr_read_f64(uint64_t addr) {
  if (addr == 0) { errno = EFAULT; return 0.0; }
  double v;
  memcpy(&v, (const void *)(uintptr_t)addr, sizeof(v));
  return v;
}

static void pudu_sys_ptr_write_u8(uint64_t addr, uint8_t v) {
  if (addr == 0) { errno = EFAULT; return; }
  *(uint8_t *)(uintptr_t)addr = v;
}

static void pudu_sys_ptr_write_u16(uint64_t addr, uint16_t v) {
  if (addr == 0) { errno = EFAULT; return; }
  memcpy((void *)(uintptr_t)addr, &v, sizeof(v));
}

static void pudu_sys_ptr_write_u32(uint64_t addr, uint32_t v) {
  if (addr == 0) { errno = EFAULT; return; }
  memcpy((void *)(uintptr_t)addr, &v, sizeof(v));
}

static void pudu_sys_ptr_write_u64(uint64_t addr, uint64_t v) {
  if (addr == 0) { errno = EFAULT; return; }
  memcpy((void *)(uintptr_t)addr, &v, sizeof(v));
}

static void pudu_sys_ptr_write_i64(uint64_t addr, int64_t v) {
  if (addr == 0) { errno = EFAULT; return; }
  memcpy((void *)(uintptr_t)addr, &v, sizeof(v));
}

static void pudu_sys_ptr_write_f64(uint64_t addr, double v) {
  if (addr == 0) { errno = EFAULT; return; }
  memcpy((void *)(uintptr_t)addr, &v, sizeof(v));
}

/* Copy bytes between a Pudu Bytes buffer and a native address. */
static int64_t pudu_sys_ptr_copy_from_bytes(uint64_t dst, const uint8_t *src, int64_t n) {
  if (dst == 0 || !src || n < 0) {
    errno = EINVAL;
    return -1;
  }
  if (n > 0) memcpy((void *)(uintptr_t)dst, src, (size_t)n);
  return n;
}

/* Direct native copy from a native address into a caller-owned mutable UInt8 buffer. */
static int64_t pudu_sys_ptr_copy_to_u8(uint64_t src, uint8_t *dst, int64_t n) {
  if ((n > 0 && (src == 0 || !dst)) || n < 0) {
    errno = EINVAL;
    return -1;
  }
  if (n > 0) memcpy(dst, (const void *)(uintptr_t)src, (size_t)n);
  return n;
}

/* Bounded thread-local hex chunk encoder (up to 4096 bytes per call) so
 * reading native memory never leaks heap storage when worker threads exit. */
static int32_t pudu_sys_ptr_read_hex(uint64_t src, int64_t n, const char **out_hex) {
  static _Thread_local char hex_buf[8193];
  static const char digits[] = "0123456789abcdef";
  if (!out_hex || n < 0 || n > 4096 || (n > 0 && src == 0)) {
    errno = EINVAL;
    return -1;
  }
  const uint8_t *p = (const uint8_t *)(uintptr_t)src;
  for (int64_t i = 0; i < n; ++i) {
    hex_buf[(size_t)i * 2U] = digits[p[i] >> 4];
    hex_buf[(size_t)i * 2U + 1U] = digits[p[i] & 0x0FU];
  }
  hex_buf[(size_t)n * 2U] = '\0';
  *out_hex = hex_buf;
  return 0;
}

/* Volatile MMIO register loads and stores with explicit access widths and
 * strict alignment guards so unaligned addresses never trigger UB. */
static uint8_t pudu_sys_mmio_read_u8(uint64_t addr) {
  if (addr == 0) { errno = EINVAL; return 0; }
  return *(const volatile uint8_t *)(uintptr_t)addr;
}

static uint16_t pudu_sys_mmio_read_u16(uint64_t addr) {
  if (addr == 0 || (addr & 1ULL) != 0) { errno = EINVAL; return 0; }
  return *(const volatile uint16_t *)(uintptr_t)addr;
}

static uint32_t pudu_sys_mmio_read_u32(uint64_t addr) {
  if (addr == 0 || (addr & 3ULL) != 0) { errno = EINVAL; return 0; }
  return *(const volatile uint32_t *)(uintptr_t)addr;
}

static uint64_t pudu_sys_mmio_read_u64(uint64_t addr) {
  if (addr == 0 || (addr & 7ULL) != 0) { errno = EINVAL; return 0; }
  return *(const volatile uint64_t *)(uintptr_t)addr;
}

static void pudu_sys_mmio_write_u8(uint64_t addr, uint8_t v) {
  if (addr == 0) { errno = EINVAL; return; }
  *(volatile uint8_t *)(uintptr_t)addr = v;
}

static void pudu_sys_mmio_write_u16(uint64_t addr, uint16_t v) {
  if (addr == 0 || (addr & 1ULL) != 0) { errno = EINVAL; return; }
  *(volatile uint16_t *)(uintptr_t)addr = v;
}

static void pudu_sys_mmio_write_u32(uint64_t addr, uint32_t v) {
  if (addr == 0 || (addr & 3ULL) != 0) { errno = EINVAL; return; }
  *(volatile uint32_t *)(uintptr_t)addr = v;
}

static void pudu_sys_mmio_write_u64(uint64_t addr, uint64_t v) {
  if (addr == 0 || (addr & 7ULL) != 0) { errno = EINVAL; return; }
  *(volatile uint64_t *)(uintptr_t)addr = v;
}

#endif
