/* POSIX.1-2024 native compatibility shim: file descriptors, memory mapping,
 * stat, sockets, poll, signals, dynamic loading, clocks, utsname, and rlimit. */

#ifndef PUDU_SYS_POSIX_H
#define PUDU_SYS_POSIX_H

#include <errno.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#if !defined(_WIN32)
#include <dlfcn.h>
#include <fcntl.h>
#include <poll.h>
#include <signal.h>
#include <sys/mman.h>
#include <sys/resource.h>
#include <sys/socket.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/utsname.h>
#include <time.h>
#include <unistd.h>
#endif

static int32_t pudu_sys_posix_available(void) {
#if !defined(_WIN32)
  return 1;
#else
  return 0;
#endif
}

/* Host POSIX constant queries so Pudu never hardcodes platform-divergent flags. */
static int32_t pudu_sys_posix_const(int32_t which) {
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

/* File descriptor and unistd operations. */
static int32_t pudu_sys_posix_open(const char *path, int32_t flags, int32_t mode) {
#if !defined(_WIN32)
  if (!path) { errno = EINVAL; return -1; }
  return (int32_t)open(path, (int)flags, (mode_t)mode);
#else
  (void)path; (void)flags; (void)mode;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_close(int32_t fd) {
#if !defined(_WIN32)
  return (int32_t)close((int)fd);
#else
  (void)fd;
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_posix_read(int32_t fd, uint64_t buf, int64_t count) {
#if !defined(_WIN32)
  if (count < 0 || (count > 0 && buf == 0)) { errno = EINVAL; return -1; }
  return (int64_t)read((int)fd, (void *)(uintptr_t)buf, (size_t)count);
#else
  (void)fd; (void)buf; (void)count;
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_posix_write(int32_t fd, uint64_t buf, int64_t count) {
#if !defined(_WIN32)
  if (count < 0 || (count > 0 && buf == 0)) { errno = EINVAL; return -1; }
  return (int64_t)write((int)fd, (const void *)(uintptr_t)buf, (size_t)count);
#else
  (void)fd; (void)buf; (void)count;
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_posix_pread(int32_t fd, uint64_t buf, int64_t count, int64_t offset) {
#if !defined(_WIN32)
  if (count < 0 || (count > 0 && buf == 0)) { errno = EINVAL; return -1; }
  return (int64_t)pread((int)fd, (void *)(uintptr_t)buf, (size_t)count, (off_t)offset);
#else
  (void)fd; (void)buf; (void)count; (void)offset;
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_posix_pwrite(int32_t fd, uint64_t buf, int64_t count, int64_t offset) {
#if !defined(_WIN32)
  if (count < 0 || (count > 0 && buf == 0)) { errno = EINVAL; return -1; }
  return (int64_t)pwrite((int)fd, (const void *)(uintptr_t)buf, (size_t)count, (off_t)offset);
#else
  (void)fd; (void)buf; (void)count; (void)offset;
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_posix_lseek(int32_t fd, int64_t offset, int32_t whence) {
#if !defined(_WIN32)
  return (int64_t)lseek((int)fd, (off_t)offset, (int)whence);
#else
  (void)fd; (void)offset; (void)whence;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_fsync(int32_t fd) {
#if !defined(_WIN32)
  return (int32_t)fsync((int)fd);
#else
  (void)fd;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_ftruncate(int32_t fd, int64_t length) {
#if !defined(_WIN32)
  return (int32_t)ftruncate((int)fd, (off_t)length);
#else
  (void)fd; (void)length;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_dup(int32_t fd) {
#if !defined(_WIN32)
  return (int32_t)dup((int)fd);
#else
  (void)fd;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_dup2(int32_t oldfd, int32_t newfd) {
#if !defined(_WIN32)
  return (int32_t)dup2((int)oldfd, (int)newfd);
#else
  (void)oldfd; (void)newfd;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_pipe(int32_t *out_read_fd, int32_t *out_write_fd) {
#if !defined(_WIN32)
  int fds[2] = {-1, -1};
  int rc = pipe(fds);
  if (rc == 0) {
    if (out_read_fd) *out_read_fd = (int32_t)fds[0];
    if (out_write_fd) *out_write_fd = (int32_t)fds[1];
  }
  return (int32_t)rc;
#else
  (void)out_read_fd; (void)out_write_fd;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_isatty(int32_t fd) {
#if !defined(_WIN32)
  return (int32_t)isatty((int)fd);
#else
  (void)fd;
  errno = ENOSYS;
  return 0;
#endif
}

static int32_t pudu_sys_posix_access(const char *path, int32_t mode) {
#if !defined(_WIN32)
  if (!path) { errno = EINVAL; return -1; }
  return (int32_t)access(path, (int)mode);
#else
  (void)path; (void)mode;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_unlink(const char *path) {
#if !defined(_WIN32)
  if (!path) { errno = EINVAL; return -1; }
  return (int32_t)unlink(path);
#else
  (void)path;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_getpid(void) {
#if !defined(_WIN32)
  return (int32_t)getpid();
#else
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_getppid(void) {
#if !defined(_WIN32)
  return (int32_t)getppid();
#else
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_getuid(void) {
#if !defined(_WIN32)
  return (int32_t)getuid();
#else
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_geteuid(void) {
#if !defined(_WIN32)
  return (int32_t)geteuid();
#else
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_getgid(void) {
#if !defined(_WIN32)
  return (int32_t)getgid();
#else
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_getegid(void) {
#if !defined(_WIN32)
  return (int32_t)getegid();
#else
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_posix_sysconf(int32_t name) {
#if !defined(_WIN32)
  return (int64_t)sysconf((int)name);
#else
  (void)name;
  errno = ENOSYS;
  return -1;
#endif
}

/* Memory mapping from <sys/mman.h>. Returns 0 on MAP_FAILED so callers inspect errno. */
static uint64_t pudu_sys_posix_mmap(uint64_t addr, int64_t length, int32_t prot, int32_t flags, int32_t fd, int64_t offset) {
#if !defined(_WIN32)
  if (length <= 0) { errno = EINVAL; return 0; }
  void *p = mmap((void *)(uintptr_t)addr, (size_t)length, (int)prot, (int)flags, (int)fd, (off_t)offset);
  if (p == MAP_FAILED) return 0;
  return (uint64_t)(uintptr_t)p;
#else
  (void)addr; (void)length; (void)prot; (void)flags; (void)fd; (void)offset;
  errno = ENOSYS;
  return 0;
#endif
}

static int32_t pudu_sys_posix_munmap(uint64_t addr, int64_t length) {
#if !defined(_WIN32)
  if (addr == 0 || length <= 0) { errno = EINVAL; return -1; }
  return (int32_t)munmap((void *)(uintptr_t)addr, (size_t)length);
#else
  (void)addr; (void)length;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_mprotect(uint64_t addr, int64_t length, int32_t prot) {
#if !defined(_WIN32)
  if (addr == 0 || length <= 0) { errno = EINVAL; return -1; }
  return (int32_t)mprotect((void *)(uintptr_t)addr, (size_t)length, (int)prot);
#else
  (void)addr; (void)length; (void)prot;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_msync(uint64_t addr, int64_t length, int32_t flags) {
#if !defined(_WIN32)
  if (addr == 0 || length <= 0) { errno = EINVAL; return -1; }
  return (int32_t)msync((void *)(uintptr_t)addr, (size_t)length, (int)flags);
#else
  (void)addr; (void)length; (void)flags;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_mlock(uint64_t addr, int64_t length) {
#if !defined(_WIN32)
  if (addr == 0 || length <= 0) { errno = EINVAL; return -1; }
  return (int32_t)mlock((const void *)(uintptr_t)addr, (size_t)length);
#else
  (void)addr; (void)length;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_munlock(uint64_t addr, int64_t length) {
#if !defined(_WIN32)
  if (addr == 0 || length <= 0) { errno = EINVAL; return -1; }
  return (int32_t)munlock((const void *)(uintptr_t)addr, (size_t)length);
#else
  (void)addr; (void)length;
  errno = ENOSYS;
  return -1;
#endif
}

/* File metadata from <sys/stat.h>. */
static int32_t pudu_sys_posix_stat(const char *path, int64_t *out_size, int64_t *out_mode, int64_t *out_mtime) {
#if !defined(_WIN32)
  if (!path) { errno = EINVAL; return -1; }
  struct stat st;
  if (stat(path, &st) != 0) return -1;
  if (out_size) *out_size = (int64_t)st.st_size;
  if (out_mode) *out_mode = (int64_t)st.st_mode;
  if (out_mtime) *out_mtime = (int64_t)st.st_mtime;
  return 0;
#else
  (void)path; (void)out_size; (void)out_mode; (void)out_mtime;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_fstat(int32_t fd, int64_t *out_size, int64_t *out_mode, int64_t *out_mtime) {
#if !defined(_WIN32)
  struct stat st;
  if (fstat((int)fd, &st) != 0) return -1;
  if (out_size) *out_size = (int64_t)st.st_size;
  if (out_mode) *out_mode = (int64_t)st.st_mode;
  if (out_mtime) *out_mtime = (int64_t)st.st_mtime;
  return 0;
#else
  (void)fd; (void)out_size; (void)out_mode; (void)out_mtime;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_mkdir(const char *path, int32_t mode) {
#if !defined(_WIN32)
  if (!path) { errno = EINVAL; return -1; }
  return (int32_t)mkdir(path, (mode_t)mode);
#else
  (void)path; (void)mode;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_chmod(const char *path, int32_t mode) {
#if !defined(_WIN32)
  if (!path) { errno = EINVAL; return -1; }
  return (int32_t)chmod(path, (mode_t)mode);
#else
  (void)path; (void)mode;
  errno = ENOSYS;
  return -1;
#endif
}

/* Dynamic loading from <dlfcn.h>. */
static uint64_t pudu_sys_posix_dlopen(const char *path, int32_t flags) {
#if !defined(_WIN32)
  const char *p = (path && path[0] != '\0') ? path : NULL;
  void *h = dlopen(p, (int)flags);
  return (uint64_t)(uintptr_t)h;
#else
  (void)path; (void)flags;
  errno = ENOSYS;
  return 0;
#endif
}

static uint64_t pudu_sys_posix_dlsym(uint64_t handle, const char *symbol) {
#if !defined(_WIN32)
  if (!symbol) return 0;
  void *p = dlsym((void *)(uintptr_t)handle, symbol);
  return (uint64_t)(uintptr_t)p;
#else
  (void)handle; (void)symbol;
  errno = ENOSYS;
  return 0;
#endif
}

static int32_t pudu_sys_posix_dlclose(uint64_t handle) {
#if !defined(_WIN32)
  if (handle == 0) { errno = EINVAL; return -1; }
  return (int32_t)dlclose((void *)(uintptr_t)handle);
#else
  (void)handle;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_dlerror(const char **out_err) {
#if !defined(_WIN32)
  if (!out_err) return -1;
  const char *msg = dlerror();
  if (!msg) return 0;
  *out_err = msg;
  return 1;
#else
  (void)out_err;
  errno = ENOSYS;
  return -1;
#endif
}

/* Clocks and sleep from <time.h>. */
static int64_t pudu_sys_posix_clock_gettime_ns(int32_t clock_id) {
#if !defined(_WIN32)
  struct timespec ts;
  if (clock_gettime((clockid_t)clock_id, &ts) != 0) return -1;
  return (int64_t)ts.tv_sec * 1000000000LL + (int64_t)ts.tv_nsec;
#else
  (void)clock_id;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_nanosleep(int64_t nanos) {
#if !defined(_WIN32)
  if (nanos < 0) { errno = EINVAL; return -1; }
  struct timespec req;
  req.tv_sec = (time_t)(nanos / 1000000000LL);
  req.tv_nsec = (long)(nanos % 1000000000LL);
  return (int32_t)nanosleep(&req, NULL);
#else
  (void)nanos;
  errno = ENOSYS;
  return -1;
#endif
}

/* System identity from <sys/utsname.h>. */
static int32_t pudu_sys_posix_uname_field(int32_t field, const char **out_text) {
#if !defined(_WIN32)
  static _Thread_local struct utsname cached;
  if (!out_text) return -1;
  if (uname(&cached) != 0) return -1;
  switch (field) {
  case 0: *out_text = cached.sysname; return 0;
  case 1: *out_text = cached.nodename; return 0;
  case 2: *out_text = cached.release; return 0;
  case 3: *out_text = cached.version; return 0;
  case 4: *out_text = cached.machine; return 0;
  default: errno = EINVAL; return -1;
  }
#else
  (void)field; (void)out_text;
  errno = ENOSYS;
  return -1;
#endif
}

/* Signals, sockets, poll, and resource limits. */
static int32_t pudu_sys_posix_kill(int32_t pid, int32_t sig) {
#if !defined(_WIN32)
  return (int32_t)kill((pid_t)pid, (int)sig);
#else
  (void)pid; (void)sig;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_raise(int32_t sig) {
#if !defined(_WIN32)
  return (int32_t)raise((int)sig);
#else
  (void)sig;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_socket(int32_t domain, int32_t type, int32_t protocol) {
#if !defined(_WIN32)
  return (int32_t)socket((int)domain, (int)type, (int)protocol);
#else
  (void)domain; (void)type; (void)protocol;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_shutdown(int32_t fd, int32_t how) {
#if !defined(_WIN32)
  return (int32_t)shutdown((int)fd, (int)how);
#else
  (void)fd; (void)how;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_poll_fd(int32_t fd, int32_t events, int32_t timeout_ms, int32_t *out_revents) {
#if !defined(_WIN32)
  struct pollfd pfd;
  pfd.fd = (int)fd;
  pfd.events = (short)events;
  pfd.revents = 0;
  int rc = poll(&pfd, 1, (int)timeout_ms);
  if (out_revents) *out_revents = (int32_t)pfd.revents;
  return (int32_t)rc;
#else
  (void)fd; (void)events; (void)timeout_ms; (void)out_revents;
  errno = ENOSYS;
  return -1;
#endif
}

static int32_t pudu_sys_posix_getrlimit(int32_t resource, int64_t *out_cur, int64_t *out_max) {
#if !defined(_WIN32)
  struct rlimit rl;
  if (getrlimit((int)resource, &rl) != 0) return -1;
  if (out_cur) *out_cur = (rl.rlim_cur == RLIM_INFINITY) ? -1 : (int64_t)rl.rlim_cur;
  if (out_max) *out_max = (rl.rlim_max == RLIM_INFINITY) ? -1 : (int64_t)rl.rlim_max;
  return 0;
#else
  (void)resource; (void)out_cur; (void)out_max;
  errno = ENOSYS;
  return -1;
#endif
}

static int64_t pudu_sys_posix_max_rss_bytes(void) {
#if !defined(_WIN32)
  struct rusage ru;
  if (getrusage(RUSAGE_SELF, &ru) != 0) return -1;
#if defined(__APPLE__)
  return (int64_t)ru.ru_maxrss;
#else
  return (int64_t)ru.ru_maxrss * 1024LL;
#endif
#else
  errno = ENOSYS;
  return -1;
#endif
}

#endif
