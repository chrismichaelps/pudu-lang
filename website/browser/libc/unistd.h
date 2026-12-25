#ifndef BROWSER_UNISTD_H
#define BROWSER_UNISTD_H
#include <sys/types.h>
ssize_t read(int descriptor, void *to, size_t count);
ssize_t write(int descriptor, const void *from, size_t count);
int close(int descriptor);
int isatty(int descriptor);
#endif
