#ifndef BROWSER_FCNTL_H
#define BROWSER_FCNTL_H
enum { O_RDONLY = 0, O_WRONLY = 1, O_RDWR = 2, O_ACCMODE = 3, O_CREAT = 0100, O_EXCL = 0200, O_TRUNC = 01000, O_APPEND = 02000, O_NONBLOCK = 04000, O_CLOEXEC = 02000000 };
int open(const char *path, int flags, ...);
#endif
