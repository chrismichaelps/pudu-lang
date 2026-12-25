#ifndef BROWSER_STDLIB_H
#define BROWSER_STDLIB_H
#include <stddef.h>
#define EXIT_SUCCESS 0
#define EXIT_FAILURE 1
void *malloc(size_t size);
void *calloc(size_t count, size_t size);
void *realloc(void *held, size_t size);
void free(void *held);
_Noreturn void abort(void);
_Noreturn void exit(int status);
_Noreturn void _Exit(int status);
int atexit(void (*handler)(void));
char *getenv(const char *name);
#endif
