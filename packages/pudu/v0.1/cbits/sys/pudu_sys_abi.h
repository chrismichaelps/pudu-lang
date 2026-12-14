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

#if defined(_WIN32)
#include <sys/types.h>
typedef intptr_t pudu_ssize_t;
typedef int64_t pudu_off_t;
typedef int pudu_pid_t;
typedef unsigned int pudu_uid_t;
typedef unsigned int pudu_gid_t;
typedef unsigned int pudu_mode_t;
typedef int pudu_socklen_t;
#else
#include <sys/types.h>
#include <sys/socket.h>
#include <unistd.h>
typedef ssize_t pudu_ssize_t;
typedef off_t pudu_off_t;
typedef pid_t pudu_pid_t;
typedef uid_t pudu_uid_t;
typedef gid_t pudu_gid_t;
typedef mode_t pudu_mode_t;
typedef socklen_t pudu_socklen_t;
#endif

/* Platform OS identifiers returned by pudu_sys_platform_os. */
#define PUDU_OS_UNKNOWN 0
#define PUDU_OS_LINUX   1
#define PUDU_OS_DARWIN  2
#define PUDU_OS_FREEBSD 3
#define PUDU_OS_OPENBSD 4
#define PUDU_OS_NETBSD  5
#define PUDU_OS_WINDOWS 6

/* Target architecture identifiers returned by pudu_sys_platform_arch. */
#define PUDU_ARCH_UNKNOWN 0
#define PUDU_ARCH_X86_64  1
#define PUDU_ARCH_AARCH64 2
#define PUDU_ARCH_X86     3
#define PUDU_ARCH_ARM     4
#define PUDU_ARCH_RISCV64 5
#define PUDU_ARCH_RISCV32 6

static int32_t pudu_sys_platform_os(void) {
#if defined(__linux__)
  return PUDU_OS_LINUX;
#elif defined(__APPLE__)
  return PUDU_OS_DARWIN;
#elif defined(__FreeBSD__)
  return PUDU_OS_FREEBSD;
#elif defined(__OpenBSD__)
  return PUDU_OS_OPENBSD;
#elif defined(__NetBSD__)
  return PUDU_OS_NETBSD;
#elif defined(_WIN32)
  return PUDU_OS_WINDOWS;
#else
  return PUDU_OS_UNKNOWN;
#endif
}

static int32_t pudu_sys_platform_arch(void) {
#if defined(__x86_64__) || defined(_M_X64)
  return PUDU_ARCH_X86_64;
#elif defined(__aarch64__) || defined(_M_ARM64)
  return PUDU_ARCH_AARCH64;
#elif defined(__i386__) || defined(_M_IX86)
  return PUDU_ARCH_X86;
#elif defined(__arm__) || defined(_M_ARM)
  return PUDU_ARCH_ARM;
#elif defined(__riscv) && (__riscv_xlen == 64)
  return PUDU_ARCH_RISCV64;
#elif defined(__riscv) && (__riscv_xlen == 32)
  return PUDU_ARCH_RISCV32;
#else
  return PUDU_ARCH_UNKNOWN;
#endif
}

static int32_t pudu_sys_is_little_endian(void) {
  const uint16_t probe = 0x0102U;
  const unsigned char *bytes = (const unsigned char *)&probe;
  return bytes[0] == 0x02U ? 1 : 0;
}

/* Query sizeof for target C and POSIX primitive types by selector id. */
static int64_t pudu_sys_c_sizeof(int32_t kind) {
  switch (kind) {
  case 0:  return (int64_t)sizeof(char);
  case 1:  return (int64_t)sizeof(short);
  case 2:  return (int64_t)sizeof(int);
  case 3:  return (int64_t)sizeof(long);
  case 4:  return (int64_t)sizeof(long long);
  case 5:  return (int64_t)sizeof(float);
  case 6:  return (int64_t)sizeof(double);
  case 7:  return (int64_t)sizeof(long double);
  case 8:  return (int64_t)sizeof(_Bool);
  case 9:  return (int64_t)sizeof(void *);
  case 10: return (int64_t)sizeof(size_t);
  case 11: return (int64_t)sizeof(ptrdiff_t);
  case 12: return (int64_t)sizeof(intptr_t);
  case 13: return (int64_t)sizeof(uintptr_t);
  case 14: return (int64_t)sizeof(pudu_ssize_t);
  case 15: return (int64_t)sizeof(pudu_off_t);
  case 16: return (int64_t)sizeof(time_t);
  case 17: return (int64_t)sizeof(pudu_pid_t);
  case 18: return (int64_t)sizeof(pudu_uid_t);
  case 19: return (int64_t)sizeof(pudu_gid_t);
  case 20: return (int64_t)sizeof(pudu_mode_t);
  case 21: return (int64_t)sizeof(pudu_socklen_t);
  default: return -1;
  }
}

/* Query _Alignof for target C primitive types by selector id. */
static int64_t pudu_sys_c_alignof(int32_t kind) {
  switch (kind) {
  case 0:  return (int64_t)_Alignof(char);
  case 1:  return (int64_t)_Alignof(short);
  case 2:  return (int64_t)_Alignof(int);
  case 3:  return (int64_t)_Alignof(long);
  case 4:  return (int64_t)_Alignof(long long);
  case 5:  return (int64_t)_Alignof(float);
  case 6:  return (int64_t)_Alignof(double);
  case 7:  return (int64_t)_Alignof(long double);
  case 8:  return (int64_t)_Alignof(_Bool);
  case 9:  return (int64_t)_Alignof(void *);
  case 10: return (int64_t)_Alignof(size_t);
  case 11: return (int64_t)_Alignof(ptrdiff_t);
  case 12: return (int64_t)_Alignof(max_align_t);
  default: return -1;
  }
}

/* Thread-local errno access and host error code table. */
static int32_t pudu_sys_errno_get(void) {
  return (int32_t)errno;
}

static void pudu_sys_errno_set(int32_t code) {
  errno = (int)code;
}

static int32_t pudu_sys_errno_const(int32_t which) {
  switch (which) {
  case 0:  return EPERM;
  case 1:  return ENOENT;
  case 2:  return ESRCH;
  case 3:  return EINTR;
  case 4:  return EIO;
  case 5:  return EBADF;
  case 6:  return EAGAIN;
  case 7:  return ENOMEM;
  case 8:  return EACCES;
  case 9:  return EFAULT;
  case 10: return EBUSY;
  case 11: return EEXIST;
  case 12: return ENOTDIR;
  case 13: return EISDIR;
  case 14: return EINVAL;
  case 15: return EMFILE;
  case 16: return ENOSPC;
  case 17: return ESPIPE;
  case 18: return EROFS;
  case 19: return EPIPE;
  case 20: return ERANGE;
  case 21: return ENOSYS;
#ifdef ETIMEDOUT
  case 22: return ETIMEDOUT;
#endif
#ifdef ECONNREFUSED
  case 23: return ECONNREFUSED;
#endif
#ifdef EADDRINUSE
  case 24: return EADDRINUSE;
#endif
  default: return -1;
  }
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
