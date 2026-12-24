#ifndef BROWSER_PTHREAD_H
#define BROWSER_PTHREAD_H
#include <errno.h>
#include <time.h>
/* The program is one thread: locks are free and a wait would never be answered. */
typedef int pthread_mutex_t;
typedef int pthread_cond_t;
#define PTHREAD_MUTEX_INITIALIZER 0
#define PTHREAD_COND_INITIALIZER 0
static inline int pthread_mutex_lock(pthread_mutex_t *held) { (void)held; return 0; }
static inline int pthread_mutex_unlock(pthread_mutex_t *held) { (void)held; return 0; }
static inline int pthread_cond_init(pthread_cond_t *held, const void *settings) { (void)held; (void)settings; return 0; }
static inline int pthread_cond_signal(pthread_cond_t *held) { (void)held; return 0; }
static inline int pthread_cond_broadcast(pthread_cond_t *held) { (void)held; return 0; }
static inline int pthread_cond_wait(pthread_cond_t *held, pthread_mutex_t *lock) { (void)held; (void)lock; __builtin_trap(); }
static inline int pthread_cond_timedwait(pthread_cond_t *held, pthread_mutex_t *lock, const struct timespec *until) { (void)held; (void)lock; (void)until; return ETIMEDOUT; }
#endif
