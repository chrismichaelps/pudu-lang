/* ISO C23 standard library compatibility shim: stdlib, string, stdio, time,
 * limits, stdbit, and checked integer arithmetic. */

#ifndef PUDU_SYS_C23_H
#define PUDU_SYS_C23_H

#include <errno.h>
#include <limits.h>
#include <math.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#if defined(_WIN32)
#include <malloc.h>
#endif

/* Allocation and deallocation preserving native C allocator ownership. */
static uint64_t pudu_sys_c_malloc(int64_t size) {
  if (size < 0) {
    errno = EINVAL;
    return 0;
  }
  void *p = malloc((size_t)size);
  return (uint64_t)(uintptr_t)p;
}

static uint64_t pudu_sys_c_calloc(int64_t count, int64_t size) {
  if (count < 0 || size < 0) {
    errno = EINVAL;
    return 0;
  }
  void *p = calloc((size_t)count, (size_t)size);
  return (uint64_t)(uintptr_t)p;
}

static uint64_t pudu_sys_c_realloc(uint64_t addr, int64_t size) {
  if (size < 0) {
    errno = EINVAL;
    return 0;
  }
  void *p = realloc((void *)(uintptr_t)addr, (size_t)size);
  return (uint64_t)(uintptr_t)p;
}

static void pudu_sys_c_free(uint64_t addr) {
  free((void *)(uintptr_t)addr);
}

static uint64_t pudu_sys_c_aligned_alloc(int64_t alignment, int64_t size) {
  if (alignment <= 0 || size < 0 || (alignment & (alignment - 1)) != 0) {
    errno = EINVAL;
    return 0;
  }
#if defined(_WIN32)
  void *p = _aligned_malloc((size_t)size, (size_t)alignment);
  return (uint64_t)(uintptr_t)p;
#else
  size_t align = (size_t)alignment;
  if (align < sizeof(void *)) align = sizeof(void *);
  void *p = NULL;
  int rc = posix_memalign(&p, align, (size_t)size);
  if (rc != 0) {
    errno = rc;
    return 0;
  }
  return (uint64_t)(uintptr_t)p;
#endif
}

static void pudu_sys_c_aligned_free(uint64_t addr) {
#if defined(_WIN32)
  _aligned_free((void *)(uintptr_t)addr);
#else
  free((void *)(uintptr_t)addr);
#endif
}

/* Memory and string primitives from <string.h>. */
static uint64_t pudu_sys_c_memcpy(uint64_t dst, uint64_t src, int64_t n) {
  if (n > 0) memcpy((void *)(uintptr_t)dst, (const void *)(uintptr_t)src, (size_t)n);
  return dst;
}

static uint64_t pudu_sys_c_memmove(uint64_t dst, uint64_t src, int64_t n) {
  if (n > 0) memmove((void *)(uintptr_t)dst, (const void *)(uintptr_t)src, (size_t)n);
  return dst;
}

static uint64_t pudu_sys_c_memset(uint64_t dst, int32_t byte_val, int64_t n) {
  if (n > 0) memset((void *)(uintptr_t)dst, (int)byte_val, (size_t)n);
  return dst;
}

static int32_t pudu_sys_c_memcmp(uint64_t a, uint64_t b, int64_t n) {
  if (n <= 0) return 0;
  return (int32_t)memcmp((const void *)(uintptr_t)a, (const void *)(uintptr_t)b, (size_t)n);
}

static uint64_t pudu_sys_c_memchr(uint64_t ptr, int32_t byte_val, int64_t n) {
  if (n <= 0 || ptr == 0) return 0;
  const void *found = memchr((const void *)(uintptr_t)ptr, (int)byte_val, (size_t)n);
  return (uint64_t)(uintptr_t)found;
}

static int64_t pudu_sys_c_strlen(uint64_t ptr) {
  if (ptr == 0) return 0;
  return (int64_t)strlen((const char *)(uintptr_t)ptr);
}

static int32_t pudu_sys_c_strcmp(uint64_t a, uint64_t b) {
  return (int32_t)strcmp((const char *)(uintptr_t)a, (const char *)(uintptr_t)b);
}

static int32_t pudu_sys_c_strncmp(uint64_t a, uint64_t b, int64_t n) {
  if (n <= 0) return 0;
  return (int32_t)strncmp((const char *)(uintptr_t)a, (const char *)(uintptr_t)b, (size_t)n);
}

/* Environment and numeric parsing from <stdlib.h>. */
static int32_t pudu_sys_c_getenv(const char *name, const char **out_val) {
  if (!name || !out_val) return -1;
  const char *v = getenv(name);
  if (!v) return 0;
  *out_val = v;
  return 1;
}

static int32_t pudu_sys_c_strtol(const char *text, int32_t base, int64_t *out_val) {
  if (!text || !out_val) {
    errno = EINVAL;
    return -1;
  }
  char *end = NULL;
  errno = 0;
  long long v = strtoll(text, &end, (int)base);
  if (end == text || errno == ERANGE) return -1;
  *out_val = (int64_t)v;
  return 0;
}

static int32_t pudu_sys_c_strtod(const char *text, double *out_val) {
  if (!text || !out_val) {
    errno = EINVAL;
    return -1;
  }
  char *end = NULL;
  errno = 0;
  double v = strtod(text, &end);
  if (end == text || errno == ERANGE) return -1;
  *out_val = v;
  return 0;
}

/* Standard I/O streams from <stdio.h>. */
static uint64_t pudu_sys_c_fopen(const char *path, const char *mode) {
  if (!path || !mode) {
    errno = EINVAL;
    return 0;
  }
  FILE *f = fopen(path, mode);
  return (uint64_t)(uintptr_t)f;
}

static int32_t pudu_sys_c_fclose(uint64_t stream) {
  if (stream == 0) {
    errno = EBADF;
    return EOF;
  }
  return (int32_t)fclose((FILE *)(uintptr_t)stream);
}

static int64_t pudu_sys_c_fread(uint64_t dst, int64_t size, int64_t count, uint64_t stream) {
  if (dst == 0 || stream == 0 || size < 0 || count < 0) {
    errno = EINVAL;
    return 0;
  }
  return (int64_t)fread((void *)(uintptr_t)dst, (size_t)size, (size_t)count, (FILE *)(uintptr_t)stream);
}

static int64_t pudu_sys_c_fwrite(uint64_t src, int64_t size, int64_t count, uint64_t stream) {
  if (src == 0 || stream == 0 || size < 0 || count < 0) {
    errno = EINVAL;
    return 0;
  }
  return (int64_t)fwrite((const void *)(uintptr_t)src, (size_t)size, (size_t)count, (FILE *)(uintptr_t)stream);
}

static int32_t pudu_sys_c_fflush(uint64_t stream) {
  return (int32_t)fflush(stream == 0 ? NULL : (FILE *)(uintptr_t)stream);
}

static int32_t pudu_sys_c_fseek(uint64_t stream, int64_t offset, int32_t whence) {
  if (stream == 0) {
    errno = EBADF;
    return -1;
  }
#if defined(_WIN32)
  return (int32_t)_fseeki64((FILE *)(uintptr_t)stream, (__int64)offset, (int)whence);
#else
  return (int32_t)fseeko((FILE *)(uintptr_t)stream, (off_t)offset, (int)whence);
#endif
}

static int64_t pudu_sys_c_ftell(uint64_t stream) {
  if (stream == 0) {
    errno = EBADF;
    return -1;
  }
#if defined(_WIN32)
  return (int64_t)_ftelli64((FILE *)(uintptr_t)stream);
#else
  return (int64_t)ftello((FILE *)(uintptr_t)stream);
#endif
}

static void pudu_sys_c_rewind(uint64_t stream) {
  if (stream != 0) rewind((FILE *)(uintptr_t)stream);
}

static int32_t pudu_sys_c_remove(const char *path) {
  if (!path) {
    errno = EINVAL;
    return -1;
  }
  return (int32_t)remove(path);
}

static int32_t pudu_sys_c_rename(const char *old_path, const char *new_path) {
  if (!old_path || !new_path) {
    errno = EINVAL;
    return -1;
  }
  return (int32_t)rename(old_path, new_path);
}

static int32_t pudu_sys_c_seek_const(int32_t which) {
  switch (which) {
  case 0: return SEEK_SET;
  case 1: return SEEK_CUR;
  case 2: return SEEK_END;
  default: return -1;
  }
}

/* Time utilities from <time.h>. */
static int64_t pudu_sys_c_time(void) {
  return (int64_t)time(NULL);
}

static int64_t pudu_sys_c_clock(void) {
  return (int64_t)clock();
}

static int64_t pudu_sys_c_clocks_per_sec(void) {
  return (int64_t)CLOCKS_PER_SEC;
}

static int64_t pudu_sys_c_timespec_utc_ns(void) {
  struct timespec ts;
  if (timespec_get(&ts, TIME_UTC) != TIME_UTC) return -1;
  return (int64_t)ts.tv_sec * 1000000000LL + (int64_t)ts.tv_nsec;
}

/* Target limits from <limits.h>. */
static int64_t pudu_sys_c_limit(int32_t which) {
  switch (which) {
  case 0:  return (int64_t)CHAR_BIT;
  case 1:  return (int64_t)SCHAR_MIN;
  case 2:  return (int64_t)SCHAR_MAX;
  case 3:  return (int64_t)UCHAR_MAX;
  case 4:  return (int64_t)SHRT_MIN;
  case 5:  return (int64_t)SHRT_MAX;
  case 6:  return (int64_t)USHRT_MAX;
  case 7:  return (int64_t)INT_MIN;
  case 8:  return (int64_t)INT_MAX;
  case 9:  return (int64_t)UINT_MAX;
  case 10: return (int64_t)LONG_MIN;
  case 11: return (int64_t)LONG_MAX;
  case 12: return (int64_t)LLONG_MIN;
  case 13: return (int64_t)LLONG_MAX;
  default: return 0;
  }
}

/* C23 <stdckdint.h> checked signed 64-bit arithmetic. */
static int32_t pudu_sys_ckd_add_i64(int64_t a, int64_t b, int64_t *out_val) {
  uint64_t ua = (uint64_t)a;
  uint64_t ub = (uint64_t)b;
  uint64_t res = ua + ub;
  if (out_val) *out_val = (int64_t)res;
  int64_t sres = (int64_t)res;
  return ((a > 0 && b > 0 && sres < 0) || (a < 0 && b < 0 && sres >= 0)) ? 1 : 0;
}

static int32_t pudu_sys_ckd_sub_i64(int64_t a, int64_t b, int64_t *out_val) {
  uint64_t ua = (uint64_t)a;
  uint64_t ub = (uint64_t)b;
  uint64_t res = ua - ub;
  if (out_val) *out_val = (int64_t)res;
  int64_t sres = (int64_t)res;
  return ((a >= 0 && b < 0 && sres < 0) || (a < 0 && b > 0 && sres >= 0)) ? 1 : 0;
}

static int32_t pudu_sys_ckd_mul_i64(int64_t a, int64_t b, int64_t *out_val) {
#if defined(__GNUC__) || defined(__clang__)
  int64_t res = 0;
  int overflow = __builtin_mul_overflow(a, b, &res);
  if (out_val) *out_val = res;
  return overflow ? 1 : 0;
#else
  uint64_t res = (uint64_t)a * (uint64_t)b;
  if (out_val) *out_val = (int64_t)res;
  if (a == 0 || b == 0) return 0;
  if (a == INT64_MIN && b == -1) return 1;
  if (b == INT64_MIN && a == -1) return 1;
  return ((int64_t)res / a) != b ? 1 : 0;
#endif
}

/* C11/C23 <stdatomic.h> atomic operations on aligned 64-bit native memory. */
static memory_order pudu_sys_mem_order(int32_t order) {
  switch (order) {
  case 0: return memory_order_relaxed;
  case 1: return memory_order_acquire;
  case 2: return memory_order_release;
  case 3: return memory_order_acq_rel;
  default: return memory_order_seq_cst;
  }
}

static int64_t pudu_sys_atomic_load_i64(uint64_t addr, int32_t order) {
  return atomic_load_explicit((_Atomic(int64_t) *)(uintptr_t)addr, pudu_sys_mem_order(order));
}

static void pudu_sys_atomic_store_i64(uint64_t addr, int64_t val, int32_t order) {
  atomic_store_explicit((_Atomic(int64_t) *)(uintptr_t)addr, val, pudu_sys_mem_order(order));
}

static int64_t pudu_sys_atomic_exchange_i64(uint64_t addr, int64_t val, int32_t order) {
  return atomic_exchange_explicit((_Atomic(int64_t) *)(uintptr_t)addr, val, pudu_sys_mem_order(order));
}

static int64_t pudu_sys_atomic_fetch_add_i64(uint64_t addr, int64_t delta, int32_t order) {
  return atomic_fetch_add_explicit((_Atomic(int64_t) *)(uintptr_t)addr, delta, pudu_sys_mem_order(order));
}

static int64_t pudu_sys_atomic_fetch_sub_i64(uint64_t addr, int64_t delta, int32_t order) {
  return atomic_fetch_sub_explicit((_Atomic(int64_t) *)(uintptr_t)addr, delta, pudu_sys_mem_order(order));
}

static int64_t pudu_sys_atomic_fetch_and_i64(uint64_t addr, int64_t mask, int32_t order) {
  return atomic_fetch_and_explicit((_Atomic(int64_t) *)(uintptr_t)addr, mask, pudu_sys_mem_order(order));
}

static int64_t pudu_sys_atomic_fetch_or_i64(uint64_t addr, int64_t mask, int32_t order) {
  return atomic_fetch_or_explicit((_Atomic(int64_t) *)(uintptr_t)addr, mask, pudu_sys_mem_order(order));
}

static int64_t pudu_sys_atomic_fetch_xor_i64(uint64_t addr, int64_t mask, int32_t order) {
  return atomic_fetch_xor_explicit((_Atomic(int64_t) *)(uintptr_t)addr, mask, pudu_sys_mem_order(order));
}

static int32_t pudu_sys_atomic_cas_i64(uint64_t addr, int64_t expected, int64_t desired, int32_t order, int64_t *out_actual) {
  int64_t exp = expected;
  memory_order succ = pudu_sys_mem_order(order);
  memory_order fail = (succ == memory_order_release) ? memory_order_relaxed
                    : (succ == memory_order_acq_rel) ? memory_order_acquire
                    : succ;
  int ok = atomic_compare_exchange_strong_explicit((_Atomic(int64_t) *)(uintptr_t)addr, &exp, desired, succ, fail) ? 1 : 0;
  if (out_actual) *out_actual = exp;
  return ok;
}

/* ISO C23 <math.h> transcendental and IEEE 754 classification functions. */
static double pudu_sys_c_fma(double a, double b, double c) { return fma(a, b, c); }
static double pudu_sys_c_hypot(double a, double b) { return hypot(a, b); }
static double pudu_sys_c_cbrt(double x) { return cbrt(x); }
static double pudu_sys_c_erf(double x) { return erf(x); }
static double pudu_sys_c_erfc(double x) { return erfc(x); }
static double pudu_sys_c_tgamma(double x) { return tgamma(x); }
static double pudu_sys_c_lgamma(double x) { return lgamma(x); }
static double pudu_sys_c_copysign(double x, double y) { return copysign(x, y); }
static double pudu_sys_c_nextafter(double x, double y) { return nextafter(x, y); }
static double pudu_sys_c_scalbn(double x, int32_t n) { return scalbn(x, (int)n); }
static int32_t pudu_sys_c_isnan(double x) { return isnan(x) ? 1 : 0; }
static int32_t pudu_sys_c_isinf(double x) { return isinf(x) ? 1 : 0; }
static int32_t pudu_sys_c_isfinite(double x) { return isfinite(x) ? 1 : 0; }

#endif
