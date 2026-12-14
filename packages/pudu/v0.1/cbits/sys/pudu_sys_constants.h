/* ABI and operating system constants by selector. The headers of the target
 * this file compiles for give every value, so a call with a literal selector
 * folds to one. Included by the systems shim and by generated units. */

#ifndef PUDU_SYS_CONSTANTS_H
#define PUDU_SYS_CONSTANTS_H

#include <errno.h>
#include <limits.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <time.h>

#if !defined(_WIN32)
#include <dlfcn.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <sys/mman.h>
#include <sys/resource.h>
#endif

/* A unit may use any subset. The name's ending tells the unit splitter that
 * every unit takes a copy. */
#define PUDU_SYS_INLINE static inline __attribute__((unused))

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

/* Operating system identifiers returned by pudu_sys_platform_os. */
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

PUDU_SYS_INLINE int32_t pudu_sys_platform_os(void) {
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

PUDU_SYS_INLINE int32_t pudu_sys_platform_arch(void) {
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

PUDU_SYS_INLINE int32_t pudu_sys_is_little_endian(void) {
  const uint16_t probe = 0x0102U;
  const unsigned char *bytes = (const unsigned char *)&probe;
  return bytes[0] == 0x02U ? 1 : 0;
}

/* Query sizeof for target C and POSIX primitive types by selector id. */
PUDU_SYS_INLINE int64_t pudu_sys_c_sizeof(int32_t kind) {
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
PUDU_SYS_INLINE int64_t pudu_sys_c_alignof(int32_t kind) {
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

/* Error codes by selector. */
PUDU_SYS_INLINE int32_t pudu_sys_errno_const(int32_t which) {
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

PUDU_SYS_INLINE int32_t pudu_sys_c_seek_const(int32_t which) {
  switch (which) {
  case 0: return SEEK_SET;
  case 1: return SEEK_CUR;
  case 2: return SEEK_END;
  default: return -1;
  }
}

PUDU_SYS_INLINE int64_t pudu_sys_c_clocks_per_sec(void) {
  return (int64_t)CLOCKS_PER_SEC;
}

/* Target limits from <limits.h>. */
PUDU_SYS_INLINE int64_t pudu_sys_c_limit(int32_t which) {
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

PUDU_SYS_INLINE int32_t pudu_sys_posix_available(void) {
#if !defined(_WIN32)
  return 1;
#else
  return 0;
#endif
}

/* POSIX constants by selector. */
PUDU_SYS_INLINE int32_t pudu_sys_posix_const(int32_t which) {
#if !defined(_WIN32)
  switch (which) {
  case 0:  return O_RDONLY;
  case 1:  return O_WRONLY;
  case 2:  return O_RDWR;
  case 3:  return O_CREAT;
  case 4:  return O_EXCL;
  case 5:  return O_TRUNC;
  case 6:  return O_APPEND;
  case 7:  return O_NONBLOCK;
#ifdef O_CLOEXEC
  case 8:  return O_CLOEXEC;
#endif
  case 10: return F_OK;
  case 11: return R_OK;
  case 12: return W_OK;
  case 13: return X_OK;
  case 20: return PROT_NONE;
  case 21: return PROT_READ;
  case 22: return PROT_WRITE;
  case 23: return PROT_EXEC;
  case 24: return MAP_SHARED;
  case 25: return MAP_PRIVATE;
#ifdef MAP_ANONYMOUS
  case 26: return MAP_ANONYMOUS;
#elif defined(MAP_ANON)
  case 26: return MAP_ANON;
#endif
  case 27: return MS_SYNC;
  case 28: return MS_ASYNC;
  case 29: return MS_INVALIDATE;
  case 30: return RTLD_LAZY;
  case 31: return RTLD_NOW;
  case 32: return RTLD_LOCAL;
  case 33: return RTLD_GLOBAL;
  case 40: return CLOCK_REALTIME;
  case 41: return CLOCK_MONOTONIC;
#ifdef CLOCK_PROCESS_CPUTIME_ID
  case 42: return CLOCK_PROCESS_CPUTIME_ID;
#endif
#ifdef CLOCK_THREAD_CPUTIME_ID
  case 43: return CLOCK_THREAD_CPUTIME_ID;
#endif
  case 50: return SIGHUP;
  case 51: return SIGINT;
  case 52: return SIGQUIT;
  case 53: return SIGTERM;
  case 54: return SIGKILL;
  case 55: return SIGUSR1;
  case 56: return SIGUSR2;
  case 57: return SIGPIPE;
  case 58: return SIGALRM;
  case 60: return AF_INET;
  case 61: return AF_INET6;
  case 62: return AF_UNIX;
  case 63: return SOCK_STREAM;
  case 64: return SOCK_DGRAM;
  case 65: return SHUT_RD;
  case 66: return SHUT_WR;
  case 67: return SHUT_RDWR;
  case 68: return POLLIN;
  case 69: return POLLOUT;
  case 70: return POLLERR;
  case 71: return POLLHUP;
  case 80: return RLIMIT_NOFILE;
  case 81: return RLIMIT_STACK;
  case 82: return RLIMIT_AS;
  case 90: return _SC_PAGESIZE;
  case 91: return _SC_NPROCESSORS_ONLN;
  default: return -1;
  }
#else
  (void)which;
  errno = ENOSYS;
  return -1;
#endif
}

#endif
