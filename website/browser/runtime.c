/* The host surface a natively compiled Pudu program needs when it runs inside a browser.
 *
 * One instance answers one question: standard input is a buffer the page fills before `host_run`,
 * standard output is handed back through `host_write`, and memory is reclaimed by dropping the
 * instance. The search index is the one file there is. There are no clocks and no second thread,
 * so each of those answers plainly. */
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <time.h>
#include <unistd.h>

__attribute__((import_module("host"), import_name("write"))) void host_write(int descriptor, const void *from, size_t count);

extern unsigned char __heap_base;
int main(void);
int errno;

/* ---- Memory: size classes over a region that only grows. ---- */

#define PAGE 65536u
#define CLASSES 29
typedef struct host_block { struct host_block *next; } host_block;
typedef struct { size_t class; size_t pad; } host_header;
static host_block *host_free[CLASSES];
static uintptr_t host_top;

static size_t class_of(size_t size) {
  if (size <= 16) return 4;
  return 32u - (size_t)__builtin_clz((unsigned)(size - 1));
}

void *malloc(size_t size) {
  size_t class = class_of(size);
  if (class >= CLASSES) return NULL;
  if (host_free[class] != NULL) {
    host_block *held = host_free[class];
    host_free[class] = held->next;
    return held;
  }
  if (host_top == 0) host_top = ((uintptr_t)&__heap_base + 15u) & ~(uintptr_t)15u;
  uintptr_t at = host_top;
  uintptr_t end = at + sizeof(host_header) + ((size_t)1 << class) + 8u;
  end = (end + 15u) & ~(uintptr_t)15u;
  uintptr_t limit = (uintptr_t)__builtin_wasm_memory_size(0) * PAGE;
  if (end > limit) {
    size_t pages = (end - limit + PAGE - 1) / PAGE;
    if (pages < 64) pages = 64;
    if (__builtin_wasm_memory_grow(0, pages) == (size_t)-1) return NULL;
  }
  host_top = end;
  host_header *header = (host_header *)((at + 15u) & ~(uintptr_t)15u);
  header->class = class;
  return (unsigned char *)header + 16;
}

static size_t held_class(void *held) { return ((host_header *)((unsigned char *)held - 16))->class; }

void free(void *held) {
  if (held == NULL) return;
  size_t class = held_class(held);
  host_block *block = held;
  block->next = host_free[class];
  host_free[class] = block;
}

void *calloc(size_t count, size_t size) {
  size_t total;
  if (__builtin_mul_overflow(count, size, &total)) return NULL;
  void *made = malloc(total);
  if (made != NULL) memset(made, 0, total);
  return made;
}

void *realloc(void *held, size_t size) {
  if (held == NULL) return malloc(size);
  size_t room = (size_t)1 << held_class(held);
  if (size <= room) return held;
  void *made = malloc(size);
  if (made == NULL) return NULL;
  memcpy(made, held, room);
  free(held);
  return made;
}

/* ---- Text and bytes. ---- */

void *memcpy(void *restrict to, const void *restrict from, size_t count) { __builtin_memcpy(to, from, count); return to; }
void *memmove(void *to, const void *from, size_t count) { __builtin_memmove(to, from, count); return to; }
void *memset(void *to, int value, size_t count) { __builtin_memset(to, value, count); return to; }

int memcmp(const void *left, const void *right, size_t count) {
  const unsigned char *a = left, *b = right;
  for (size_t at = 0; at < count; ++at) if (a[at] != b[at]) return a[at] < b[at] ? -1 : 1;
  return 0;
}

void *memchr(const void *held, int value, size_t count) {
  const unsigned char *bytes = held;
  for (size_t at = 0; at < count; ++at) if (bytes[at] == (unsigned char)value) return (void *)(bytes + at);
  return NULL;
}

size_t strlen(const char *text) { size_t length = 0; while (text[length] != 0) ++length; return length; }
int strcmp(const char *left, const char *right) {
  while (*left != 0 && *left == *right) { ++left; ++right; }
  return (int)(unsigned char)*left - (int)(unsigned char)*right;
}
char *strerror(int code) { (void)code; return "unavailable in the browser"; }

/* ---- Streams: input is the question buffer, output goes to the host. ---- */

struct host_file { int descriptor; };
static FILE host_streams[3] = {{0}, {1}, {2}};
FILE *const stdin = &host_streams[0];
FILE *const stdout = &host_streams[1];
FILE *const stderr = &host_streams[2];

static const unsigned char *host_input;
static size_t host_input_length, host_input_at;

int getc_unlocked(FILE *held) { (void)held; return host_input_at < host_input_length ? host_input[host_input_at++] : EOF; }
ssize_t write(int descriptor, const void *from, size_t count) { host_write(descriptor, from, count); return (ssize_t)count; }
int isatty(int descriptor) { (void)descriptor; return 0; }
int poll(struct pollfd *watched, unsigned long count, int timeout) { (void)timeout; for (unsigned long at = 0; at < count; ++at) watched[at].revents = watched[at].events; return (int)count; }
int fflush(FILE *held) { (void)held; return 0; }
int fileno(FILE *held) { return held->descriptor; }
int ferror(FILE *held) { (void)held; return 0; }
void clearerr(FILE *held) { (void)held; }
void flockfile(FILE *held) { (void)held; }
void funlockfile(FILE *held) { (void)held; }
size_t fwrite(const void *restrict from, size_t size, size_t count, FILE *restrict to) { host_write(to->descriptor, from, size * count); return count; }
int fputs(const char *restrict text, FILE *restrict to) { host_write(to->descriptor, text, strlen(text)); return 0; }
int fputc(int value, FILE *to) { unsigned char byte = (unsigned char)value; host_write(to->descriptor, &byte, 1); return value; }

/* ---- The one file: the index, read in whole from the buffer the host filled. ---- */

#define INDEX "search-index.txt"
#define INDEX_DESCRIPTOR 3
static const unsigned char *host_index;
static size_t host_index_length, host_index_read;

int open(const char *path, int flags, ...) {
  if ((flags & O_ACCMODE) != O_RDONLY || strcmp(path, INDEX) != 0) { errno = ENOENT; return -1; }
  host_index_read = 0;
  return INDEX_DESCRIPTOR;
}
int close(int descriptor) { (void)descriptor; return 0; }
int fstat(int descriptor, struct stat *facts) {
  if (descriptor != INDEX_DESCRIPTOR) { errno = EBADF; return -1; }
  facts->st_mode = S_IFREG;
  facts->st_size = (off_t)host_index_length;
  return 0;
}
ssize_t read(int descriptor, void *to, size_t count) {
  if (descriptor != INDEX_DESCRIPTOR) { errno = EBADF; return -1; }
  size_t left = host_index_length - host_index_read;
  size_t taken = count < left ? count : left;
  memcpy(to, host_index + host_index_read, taken);
  host_index_read += taken;
  return (ssize_t)taken;
}

/* The conversions the runtime's diagnostics use: %s %d %u %c %%, with `*`, precision, and l/z sizes. */
int vsnprintf(char *restrict to, size_t size, const char *restrict format, va_list values) {
  size_t used = 0;
#define PUT(byte) do { if (used + 1 < size) to[used] = (char)(byte); ++used; } while (0)
  for (; *format != 0; ++format) {
    if (*format != '%') { PUT(*format); continue; }
    ++format;
    int width = 0, precision = -1, wide = 0;
    if (*format == '*') { width = va_arg(values, int); ++format; }
    while (*format >= '0' && *format <= '9') width = width * 10 + (*format++ - '0');
    if (*format == '.') {
      ++format; precision = 0;
      if (*format == '*') { precision = va_arg(values, int); ++format; }
      while (*format >= '0' && *format <= '9') precision = precision * 10 + (*format++ - '0');
    }
    while (*format == 'l' || *format == 'z') { wide += *format == 'l'; ++format; }
    char digits[24];
    const char *piece = digits;
    size_t length = 0;
    if (*format == 's') {
      piece = va_arg(values, const char *);
      while ((precision < 0 || length < (size_t)precision) && piece[length] != 0) ++length;
    } else if (*format == 'd' || *format == 'u') {
      int negative = 0;
      uint64_t amount;
      if (*format == 'd') {
        int64_t given = wide > 1 ? va_arg(values, long long) : va_arg(values, int);
        negative = given < 0;
        amount = negative ? 0 - (uint64_t)given : (uint64_t)given;
      } else amount = wide > 1 ? va_arg(values, unsigned long long) : va_arg(values, unsigned int);
      size_t at = sizeof digits;
      do { digits[--at] = (char)('0' + amount % 10); amount /= 10; } while (amount != 0);
      if (negative) digits[--at] = '-';
      piece = digits + at;
      length = sizeof digits - at;
    } else if (*format == 'c') { digits[0] = (char)va_arg(values, int); length = 1; }
    else { digits[0] = *format; length = 1; }
    for (int pad = (int)length; pad < width; ++pad) PUT(' ');
    for (size_t at = 0; at < length; ++at) PUT(piece[at]);
  }
#undef PUT
  if (size != 0) to[used < size ? used : size - 1] = 0;
  return (int)used;
}

int snprintf(char *restrict to, size_t size, const char *restrict format, ...) {
  va_list values;
  va_start(values, format);
  int used = vsnprintf(to, size, format, values);
  va_end(values);
  return used;
}

int fprintf(FILE *restrict to, const char *restrict format, ...) {
  char line[1024];
  va_list values;
  va_start(values, format);
  int used = vsnprintf(line, sizeof line, format, values);
  va_end(values);
  fputs(line, to);
  return used;
}

/* ---- Arithmetic the target has no instruction for. ---- */

/* The 128-bit product the compiler calls for in checked 64-bit multiplication. It is built from
 * 32-bit halves, so it never calls itself. */
__int128 __multi3(__int128 left, __int128 right) {
  uint64_t a = (uint64_t)left, b = (uint64_t)right;
  uint64_t a_low = (uint32_t)a, a_high = a >> 32, b_low = (uint32_t)b, b_high = b >> 32;
  uint64_t low = a_low * b_low;
  uint64_t cross = a_high * b_low + (low >> 32);
  uint64_t middle = a_low * b_high + (uint32_t)cross;
  uint64_t high = a_high * b_high + (cross >> 32) + (middle >> 32);
  high += a * (uint64_t)(right >> 64) + b * (uint64_t)(left >> 64);
  return (__int128)(((unsigned __int128)high << 64) | ((middle << 32) | (uint32_t)low));
}

/* ---- Process. ---- */

static void (*host_handlers[8])(void);
static size_t host_handler_count;

int atexit(void (*handler)(void)) {
  if (host_handler_count == sizeof host_handlers / sizeof *host_handlers) return 1;
  host_handlers[host_handler_count++] = handler;
  return 0;
}
static void finish(void) { while (host_handler_count != 0) host_handlers[--host_handler_count](); }
char *getenv(const char *name) { (void)name; return NULL; }
int clock_gettime(int clock, struct timespec *now) { (void)clock; now->tv_sec = 0; now->tv_nsec = 0; return 0; }
_Noreturn void abort(void) { __builtin_trap(); }
_Noreturn void exit(int status) { (void)status; finish(); __builtin_trap(); }
_Noreturn void _Exit(int status) { (void)status; __builtin_trap(); }

/* Room for the question or the index; the host copies both here, then calls `host_run`. */
__attribute__((export_name("host_reserve"))) unsigned char *host_reserve(size_t length) { return malloc(length); }

/* Runs the program over a question and the index, and answers its exit status. */
__attribute__((export_name("host_run"))) int host_run(const unsigned char *request, size_t request_length, const unsigned char *index, size_t index_length) {
  host_input = request;
  host_input_length = request_length;
  host_index = index;
  host_index_length = index_length;
  int status = main();
  finish();
  return status;
}
