/* Platform-specific native shims (Darwin, Linux, BSD, Windows) and CPU
 * intrinsics, memory barriers, and runtime feature detection. */

#ifndef PUDU_SYS_PLATFORM_H
#define PUDU_SYS_PLATFORM_H

#include <errno.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#if defined(__APPLE__)
#include <mach/mach_time.h>
#include <sys/event.h>
#include <sys/sysctl.h>
#include <sys/time.h>
#endif

#if defined(__linux__)
#include <sys/epoll.h>
#include <sys/eventfd.h>
#include <sys/mman.h>
#include <sys/random.h>
#include <sys/syscall.h>
#include <sys/sysinfo.h>
#include <sys/timerfd.h>
#endif

#if defined(__FreeBSD__) || defined(__OpenBSD__) || defined(__NetBSD__) || defined(__DragonFly__)
#include <sys/event.h>
#include <sys/sysctl.h>
#endif

#if defined(_WIN32)
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#endif

#if (defined(__x86_64__) || defined(__i386__)) && (defined(__GNUC__) || defined(__clang__))
#include <cpuid.h>
#endif

/* Darwin / macOS native interfaces. */
static int32_t pudu_sys_darwin_available(void) {
#if defined(__APPLE__)
  return 1;
#else
  return 0;
#endif
}

static int32_t pudu_sys_darwin_kqueue(void) {
#if defined(__APPLE__)
  return (int32_t)kqueue();
#else
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_darwin_kevent_poll_read(int32_t kq, int32_t fd, int32_t timeout_ms) {
#if defined(__APPLE__)
  struct kevent change;
  struct kevent ev;
  EV_SET(&change, (uintptr_t)fd, EVFILT_READ, EV_ADD | EV_ONESHOT, 0, 0, NULL);
  struct timespec ts;
  struct timespec *tsp = NULL;
  if (timeout_ms >= 0) {
    ts.tv_sec = timeout_ms / 1000;
    ts.tv_nsec = (long)(timeout_ms % 1000) * 1000000L;
    tsp = &ts;
  }
  return (int32_t)kevent((int)kq, &change, 1, &ev, 1, tsp);
#else
  (void)kq; (void)fd; (void)timeout_ms;
  errno = ENOSYS;
  return -1;
#endif
}

static uint64_t pudu_sys_darwin_mach_absolute_time(void) {
#if defined(__APPLE__)
  return (uint64_t)mach_absolute_time();
#else
  errno = ENOSYS;
  return 0;
#endif
}

static int32_t pudu_sys_darwin_mach_timebase(uint32_t *out_numer, uint32_t *out_denom) {
#if defined(__APPLE__)
  mach_timebase_info_data_t info;
  kern_return_t kr = mach_timebase_info(&info);
  if (kr != KERN_SUCCESS) return -1;
  if (out_numer) *out_numer = info.numer;
  if (out_denom) *out_denom = info.denom;
  return 0;
#else
  (void)out_numer; (void)out_denom;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_darwin_sysctl_i64(const char *name, int64_t *out_val) {
#if defined(__APPLE__)
  if (!name || !out_val) { errno = EINVAL; return -1; }
  int64_t val = 0;
  size_t len = sizeof(val);
  if (sysctlbyname(name, &val, &len, NULL, 0) != 0) {
    int32_t val32 = 0;
    size_t len32 = sizeof(val32);
    if (sysctlbyname(name, &val32, &len32, NULL, 0) != 0) return -1;
    *out_val = (int64_t)val32;
    return 0;
  }
  *out_val = val;
  return 0;
#else
  (void)name; (void)out_val;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_darwin_sysctl_str(const char *name, const char **out_text) {
#if defined(__APPLE__)
  static _Thread_local char buf[256];
  if (!name || !out_text) { errno = EINVAL; return -1; }
  size_t len = sizeof(buf) - 1;
  if (sysctlbyname(name, buf, &len, NULL, 0) != 0) return -1;
  buf[len] = '\0';
  *out_text = buf;
  return 0;
#else
  (void)name; (void)out_text;
  errno = ENOSYS;
  return -1;
#endif
}

static uint32_t pudu_sys_darwin_arc4random(void) {
#if defined(__APPLE__)
  return (uint32_t)arc4random();
#else
  errno = ENOSYS;
  return 0;
#endif
}

static uint32_t pudu_sys_darwin_arc4random_uniform(uint32_t upper) {
#if defined(__APPLE__)
  return (uint32_t)arc4random_uniform(upper);
#else
  (void)upper;
  errno = ENOSYS;
  return 0;
#endif
}

/* Linux UAPI native interfaces. */
static int32_t pudu_sys_linux_available(void) {
#if defined(__linux__)
  return 1;
#else
  return 0;
#endif
}

static int32_t pudu_sys_linux_epoll_create1(int32_t flags) {
#if defined(__linux__)
  return (int32_t)epoll_create1((int)flags);
#else
  (void)flags;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_linux_epoll_ctl(int32_t epfd, int32_t op, int32_t fd, uint32_t events) {
#if defined(__linux__)
  struct epoll_event ev;
  memset(&ev, 0, sizeof(ev));
  ev.events = events;
  ev.data.fd = (int)fd;
  return (int32_t)epoll_ctl((int)epfd, (int)op, (int)fd, &ev);
#else
  (void)epfd; (void)op; (void)fd; (void)events;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_linux_epoll_wait_one(int32_t epfd, int32_t timeout_ms, int32_t *out_fd, uint32_t *out_events) {
#if defined(__linux__)
  struct epoll_event ev;
  memset(&ev, 0, sizeof(ev));
  int rc = epoll_wait((int)epfd, &ev, 1, (int)timeout_ms);
  if (rc > 0) {
    if (out_fd) *out_fd = (int32_t)ev.data.fd;
    if (out_events) *out_events = ev.events;
  }
  return (int32_t)rc;
#else
  (void)epfd; (void)timeout_ms; (void)out_fd; (void)out_events;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_linux_eventfd(uint32_t initval, int32_t flags) {
#if defined(__linux__)
  return (int32_t)eventfd((unsigned int)initval, (int)flags);
#else
  (void)initval; (void)flags;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_linux_timerfd_create(int32_t clockid, int32_t flags) {
#if defined(__linux__)
  return (int32_t)timerfd_create((int)clockid, (int)flags);
#else
  (void)clockid; (void)flags;
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_linux_getrandom(uint64_t buf, int64_t len, uint32_t flags) {
#if defined(__linux__)
  if (len < 0 || (len > 0 && buf == 0)) { errno = EINVAL; return -1; }
#if defined(__ANDROID__)
  /* The C library wraps the call from API level 28; the kernel has it earlier. */
  return (int64_t)syscall(__NR_getrandom, (void *)(uintptr_t)buf, (size_t)len, (unsigned int)flags);
#else
  return (int64_t)getrandom((void *)(uintptr_t)buf, (size_t)len, (unsigned int)flags);
#endif
#else
  (void)buf; (void)len; (void)flags;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_linux_memfd_create(const char *name, uint32_t flags) {
#if defined(__linux__) && defined(__GLIBC__)
  if (!name) { errno = EINVAL; return -1; }
  return (int32_t)memfd_create(name, (unsigned int)flags);
#else
  (void)name; (void)flags;
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_linux_sysinfo_field(int32_t field) {
#if defined(__linux__)
  struct sysinfo si;
  if (sysinfo(&si) != 0) return -1;
  switch (field) {
  case 0: return (int64_t)si.uptime;
  case 1: return (int64_t)si.totalram * (int64_t)si.mem_unit;
  case 2: return (int64_t)si.freeram * (int64_t)si.mem_unit;
  default: errno = EINVAL; return -1;
  }
#else
  (void)field;
  errno = ENOSYS;
  return -1;
#endif
}

/* BSD native interfaces. */
static int32_t pudu_sys_bsd_available(void) {
#if defined(__FreeBSD__) || defined(__OpenBSD__) || defined(__NetBSD__) || defined(__DragonFly__)
  return 1;
#else
  return 0;
#endif
}

static int32_t pudu_sys_bsd_kqueue(void) {
#if defined(__FreeBSD__) || defined(__OpenBSD__) || defined(__NetBSD__) || defined(__DragonFly__)
  return (int32_t)kqueue();
#else
  errno = ENOSYS;
  return -1;
#endif
}

static uint32_t pudu_sys_bsd_arc4random(void) {
#if defined(__FreeBSD__) || defined(__OpenBSD__) || defined(__NetBSD__) || defined(__DragonFly__)
  return (uint32_t)arc4random();
#else
  errno = ENOSYS;
  return 0;
#endif
}

/* Win32 native interfaces. */
static int32_t pudu_sys_win_available(void) {
#if defined(_WIN32)
  return 1;
#else
  return 0;
#endif
}

static uint64_t pudu_sys_win_virtual_alloc(uint64_t addr, int64_t size, uint32_t alloc_type, uint32_t protect) {
#if defined(_WIN32)
  if (size <= 0) return 0;
  void *p = VirtualAlloc((LPVOID)(uintptr_t)addr, (SIZE_T)size, (DWORD)alloc_type, (DWORD)protect);
  return (uint64_t)(uintptr_t)p;
#else
  (void)addr; (void)size; (void)alloc_type; (void)protect;
  errno = ENOSYS;
  return 0;
#endif
}

static int32_t pudu_sys_win_virtual_free(uint64_t addr, int64_t size, uint32_t free_type) {
#if defined(_WIN32)
  return VirtualFree((LPVOID)(uintptr_t)addr, (SIZE_T)size, (DWORD)free_type) ? 1 : 0;
#else
  (void)addr; (void)size; (void)free_type;
  errno = ENOSYS;
  return 0;
#endif
}

static int32_t pudu_sys_win_virtual_protect(uint64_t addr, int64_t size, uint32_t new_protect, uint32_t *out_old) {
#if defined(_WIN32)
  DWORD old_prot = 0;
  BOOL ok = VirtualProtect((LPVOID)(uintptr_t)addr, (SIZE_T)size, (DWORD)new_protect, &old_prot);
  if (out_old) *out_old = (uint32_t)old_prot;
  return ok ? 1 : 0;
#else
  (void)addr; (void)size; (void)new_protect; (void)out_old;
  errno = ENOSYS;
  return 0;
#endif
}

static uint32_t pudu_sys_win_get_last_error(void) {
#if defined(_WIN32)
  return (uint32_t)GetLastError();
#else
  errno = ENOSYS;
  return 0;
#endif
}

static uint32_t pudu_sys_win_get_pid(void) {
#if defined(_WIN32)
  return (uint32_t)GetCurrentProcessId();
#else
  errno = ENOSYS;
  return 0;
#endif
}

static uint64_t pudu_sys_win_load_library(const char *name) {
#if defined(_WIN32)
  if (!name) return 0;
  HMODULE h = LoadLibraryA(name);
  return (uint64_t)(uintptr_t)h;
#else
  (void)name;
  errno = ENOSYS;
  return 0;
#endif
}

static uint64_t pudu_sys_win_get_proc_address(uint64_t handle, const char *symbol) {
#if defined(_WIN32)
  if (handle == 0 || !symbol) return 0;
  FARPROC p = GetProcAddress((HMODULE)(uintptr_t)handle, symbol);
  return (uint64_t)(uintptr_t)p;
#else
  (void)handle; (void)symbol;
  errno = ENOSYS;
  return 0;
#endif
}

static int32_t pudu_sys_win_free_library(uint64_t handle) {
#if defined(_WIN32)
  if (handle == 0) return 0;
  return FreeLibrary((HMODULE)(uintptr_t)handle) ? 1 : 0;
#else
  (void)handle;
  errno = ENOSYS;
  return 0;
#endif
}

static int64_t pudu_sys_win_qpc(void) {
#if defined(_WIN32)
  LARGE_INTEGER li;
  if (!QueryPerformanceCounter(&li)) return -1;
  return (int64_t)li.QuadPart;
#else
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_win_qpf(void) {
#if defined(_WIN32)
  LARGE_INTEGER li;
  if (!QueryPerformanceFrequency(&li)) return -1;
  return (int64_t)li.QuadPart;
#else
  errno = ENOSYS;
  return -1;
#endif
}

/* CPU intrinsics, bit manipulation, barriers, and runtime feature detection. */
static int32_t pudu_sys_arch_clz64(uint64_t x) {
  if (x == 0) return 64;
#if defined(__GNUC__) || defined(__clang__)
  return (int32_t)__builtin_clzll(x);
#else
  int32_t n = 0;
  for (int i = 63; i >= 0; --i) {
    if ((x >> i) & 1ULL) break;
    ++n;
  }
  return n;
#endif
}

static int32_t pudu_sys_arch_ctz64(uint64_t x) {
  if (x == 0) return 64;
#if defined(__GNUC__) || defined(__clang__)
  return (int32_t)__builtin_ctzll(x);
#else
  int32_t n = 0;
  for (int i = 0; i < 64; ++i) {
    if ((x >> i) & 1ULL) break;
    ++n;
  }
  return n;
#endif
}

static int32_t pudu_sys_arch_popcnt64(uint64_t x) {
#if defined(__GNUC__) || defined(__clang__)
  return (int32_t)__builtin_popcountll(x);
#else
  int32_t n = 0;
  while (x) {
    x &= (x - 1ULL);
    ++n;
  }
  return n;
#endif
}

static uint16_t pudu_sys_arch_bswap16(uint16_t x) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_bswap16(x);
#else
  return (uint16_t)((x >> 8) | (x << 8));
#endif
}

static uint32_t pudu_sys_arch_bswap32(uint32_t x) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_bswap32(x);
#else
  return ((x & 0x000000FFU) << 24) | ((x & 0x0000FF00U) << 8)
       | ((x & 0x00FF0000U) >> 8)  | ((x & 0xFF000000U) >> 24);
#endif
}

static uint64_t pudu_sys_arch_bswap64(uint64_t x) {
#if defined(__GNUC__) || defined(__clang__)
  return __builtin_bswap64(x);
#else
  return ((x & 0x00000000000000FFULL) << 56) | ((x & 0x000000000000FF00ULL) << 40)
       | ((x & 0x0000000000FF0000ULL) << 24) | ((x & 0x00000000FF000000ULL) << 8)
       | ((x & 0x000000FF00000000ULL) >> 8)  | ((x & 0x0000FF0000000000ULL) >> 24)
       | ((x & 0x00FF000000000000ULL) >> 40) | ((x & 0xFF00000000000000ULL) >> 56);
#endif
}

static uint64_t pudu_sys_arch_rotl64(uint64_t x, int32_t r) {
  uint32_t s = (uint32_t)r & 63U;
  return s == 0 ? x : (x << s) | (x >> (64U - s));
}

static uint64_t pudu_sys_arch_rotr64(uint64_t x, int32_t r) {
  uint32_t s = (uint32_t)r & 63U;
  return s == 0 ? x : (x >> s) | (x << (64U - s));
}

static uint64_t pudu_sys_arch_bitrev64(uint64_t x) {
  x = ((x & 0x5555555555555555ULL) << 1) | ((x >> 1) & 0x5555555555555555ULL);
  x = ((x & 0x3333333333333333ULL) << 2) | ((x >> 2) & 0x3333333333333333ULL);
  x = ((x & 0x0F0F0F0F0F0F0F0FULL) << 4) | ((x >> 4) & 0x0F0F0F0F0F0F0F0FULL);
  return pudu_sys_arch_bswap64(x);
}

static void pudu_sys_arch_fence(int32_t order) {
  switch (order) {
  case 0: atomic_thread_fence(memory_order_acquire); break;
  case 1: atomic_thread_fence(memory_order_release); break;
  case 2: atomic_thread_fence(memory_order_acq_rel); break;
  default: atomic_thread_fence(memory_order_seq_cst); break;
  }
}

static void pudu_sys_arch_cpu_relax(void) {
#if defined(__x86_64__) || defined(__i386__)
  __asm__ __volatile__("pause" ::: "memory");
#elif defined(__aarch64__)
  __asm__ __volatile__("yield" ::: "memory");
#else
  atomic_signal_fence(memory_order_seq_cst);
#endif
}

/* Feature bitmask:
 * bit 0: NEON/ASIMD, bit 1: ARM_CRC32, bit 2: ARM_AES, bit 3: ARM_SHA2
 * bit 8: SSE2, bit 9: SSE4.2, bit 10: AVX, bit 11: AVX2, bit 12: AESNI, bit 13: BMI1, bit 14: BMI2 */
static uint64_t pudu_sys_arch_features(void) {
  uint64_t mask = 0;
#if defined(__aarch64__) || defined(_M_ARM64)
  mask |= (1ULL << 0);
#if defined(__ARM_FEATURE_CRC32)
  mask |= (1ULL << 1);
#endif
#if defined(__ARM_FEATURE_CRYPTO) || defined(__ARM_FEATURE_AES)
  mask |= (1ULL << 2);
#endif
#if defined(__ARM_FEATURE_SHA2)
  mask |= (1ULL << 3);
#endif
#elif (defined(__x86_64__) || defined(__i386__)) && (defined(__GNUC__) || defined(__clang__))
  unsigned int eax = 0, ebx = 0, ecx = 0, edx = 0;
  if (__get_cpuid(1, &eax, &ebx, &ecx, &edx)) {
    if (edx & (1U << 26)) mask |= (1ULL << 8);
    if (ecx & (1U << 20)) mask |= (1ULL << 9);
    if (ecx & (1U << 28)) mask |= (1ULL << 10);
    if (ecx & (1U << 25)) mask |= (1ULL << 12);
  }
  if (__get_cpuid_count(7, 0, &eax, &ebx, &ecx, &edx)) {
    if (ebx & (1U << 5)) mask |= (1ULL << 11);
    if (ebx & (1U << 3)) mask |= (1ULL << 13);
    if (ebx & (1U << 8)) mask |= (1ULL << 14);
  }
#endif
  return mask;
}

static int32_t pudu_sys_arch_cache_line_size(void) {
#if defined(__APPLE__) && defined(__aarch64__)
  return 128;
#else
  return 64;
#endif
}

#endif
