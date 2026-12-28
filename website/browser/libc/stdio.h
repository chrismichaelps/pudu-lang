#ifndef BROWSER_STDIO_H
#define BROWSER_STDIO_H
#include <stdarg.h>
#include <stddef.h>
#define EOF (-1)
typedef struct host_file FILE;
extern FILE *const stdin;
extern FILE *const stdout;
extern FILE *const stderr;
int snprintf(char *restrict to, size_t size, const char *restrict format, ...);
int vsnprintf(char *restrict to, size_t size, const char *restrict format, va_list values);
int fprintf(FILE *restrict to, const char *restrict format, ...);
int fputs(const char *restrict text, FILE *restrict to);
int fputc(int value, FILE *to);
size_t fwrite(const void *restrict from, size_t size, size_t count, FILE *restrict to);
int fflush(FILE *held);
int fileno(FILE *held);
int ferror(FILE *held);
void clearerr(FILE *held);
int getc_unlocked(FILE *held);
void flockfile(FILE *held);
void funlockfile(FILE *held);
#endif
