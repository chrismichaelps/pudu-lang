#ifndef BROWSER_POLL_H
#define BROWSER_POLL_H
#define POLLIN 1
#define POLLOUT 4
struct pollfd { int fd; short events; short revents; };
int poll(struct pollfd *watched, unsigned long count, int timeout);
#endif
