/* The live screen: the program of an application that draws what a program on
 * the developer's machine sends and reports events back to it. The address
 * is `port:token`. */
#define _GNU_SOURCE
#define _DARWIN_C_SOURCE
#include <arpa/inet.h>
#include <errno.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <unistd.h>
#if defined(__APPLE__)
#include <CoreFoundation/CoreFoundation.h>
#include <dispatch/dispatch.h>
#else
#include <sys/system_properties.h>
#endif

extern void pudu_ui_apply(const void *stream, uint64_t length);
extern uint64_t pudu_ui_wait(void);
extern uint32_t pudu_ui_event_detail(void);
extern uint32_t pudu_ui_event_word_count(void);
extern uint32_t pudu_ui_event_word(uint32_t index);
extern const char *pudu_ui_event_text(void);

enum { PUDU_SCREEN_RESET = 6, PUDU_SCREEN_STOPPED = 2, PUDU_SCREEN_TOKEN = 32, PUDU_SCREEN_ADDRESS = 92, PUDU_SCREEN_PAUSE_US = 20000, PUDU_SCREEN_LARGEST = 64 << 20 };

static pthread_mutex_t pudu_screen_lock = PTHREAD_MUTEX_INITIALIZER;
/* The connection events go to, from its first commit on: the host may answer
   that commit before it is shown. */
static int pudu_screen_program = -1;
static char pudu_screen_address[PUDU_SCREEN_ADDRESS];

static int pudu_screen_read(int from, void *into, size_t length) {
  uint8_t *at = into;
  while (length > 0) {
    ssize_t got = read(from, at, length);
    if (got < 0 && errno == EINTR) continue;
    if (got <= 0) return 0;
    at += got;
    length -= (size_t)got;
  }
  return 1;
}

static int pudu_screen_write(int to, const void *from, size_t length) {
  const uint8_t *at = from;
  while (length > 0) {
    ssize_t sent = write(to, at, length);
    if (sent < 0 && errno == EINTR) continue;
    if (sent <= 0) return 0;
    at += sent;
    length -= (size_t)sent;
  }
  return 1;
}

static void pudu_screen_put(uint8_t *at, uint32_t word) {
  for (int byte = 0; byte < 4; byte++) at[byte] = (uint8_t)(word >> (8 * byte));
}

#if defined(__APPLE__)
/* The address the launch gave, kept for a later start from the icon. */
static void pudu_screen_find(void) {
  const char *given = getenv("PUDU_LIVE"), *folder = getenv("TMPDIR");
  char path[1024];
  FILE *kept;
  snprintf(path, sizeof path, "%s/pudu-live", folder != NULL ? folder : ".");
  if (given != NULL) {
    snprintf(pudu_screen_address, sizeof pudu_screen_address, "%s", given);
    kept = fopen(path, "w");
    if (kept != NULL) { fputs(given, kept); fclose(kept); }
    return;
  }
  kept = fopen(path, "r");
  if (kept != NULL) {
    if (fgets(pudu_screen_address, sizeof pudu_screen_address, kept) == NULL) pudu_screen_address[0] = '\0';
    fclose(kept);
  }
}

/* The host applies on its main thread, whose run loop the wait keeps turning. */
static void pudu_screen_show(const void *stream, uint32_t length) {
  dispatch_semaphore_t shown = dispatch_semaphore_create(0);
  CFRunLoopPerformBlock(CFRunLoopGetMain(), kCFRunLoopCommonModes, ^{
    pudu_ui_apply(stream, length);
    dispatch_semaphore_signal(shown);
  });
  CFRunLoopWakeUp(CFRunLoopGetMain());
  dispatch_semaphore_wait(shown, DISPATCH_TIME_FOREVER);
  dispatch_release(shown);
}
#else
static void pudu_screen_find(void) { __system_property_get("debug.pudu.live", pudu_screen_address); }
static void pudu_screen_show(const void *stream, uint32_t length) { pudu_ui_apply(stream, length); }
#endif

static int pudu_screen_connect(uint16_t port) {
  struct sockaddr_in address = {0};
  int on = 1, program = socket(AF_INET, SOCK_STREAM, 0);
  if (program < 0) return -1;
  address.sin_family = AF_INET;
  address.sin_port = htons(port);
  address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  setsockopt(program, IPPROTO_TCP, TCP_NODELAY, &on, sizeof on);
  if (connect(program, (struct sockaddr *)&address, sizeof address) == 0) return program;
  close(program);
  return -1;
}

static void pudu_screen_report_to(int program) {
  pthread_mutex_lock(&pudu_screen_lock);
  pudu_screen_program = program;
  pthread_mutex_unlock(&pudu_screen_lock);
}

/* Shows commits until the program ends. The first one clears the screen of
   the program before it in the same commit. */
static void pudu_screen_follow(int program) {
  static uint8_t *commit;
  static size_t room;
  uint32_t lead = 4;
  for (;;) {
    uint8_t head[4];
    if (!pudu_screen_read(program, head, sizeof head)) return;
    size_t length = (size_t)head[0] | (size_t)head[1] << 8 | (size_t)head[2] << 16 | (size_t)head[3] << 24;
    if (length > PUDU_SCREEN_LARGEST) {
      puts("PUDU_LIVE a commit is larger than 64 MiB; it was not shown");
      return;
    }
    if (length + lead > room) {
      uint8_t *grown = realloc(commit, length + lead);
      if (grown == NULL) return;
      commit = grown;
      room = length + lead;
    }
    if (lead > 0) pudu_screen_put(commit, PUDU_SCREEN_RESET);
    if (!pudu_screen_read(program, commit + lead, length)) return;
    if (lead > 0) pudu_screen_report_to(program);
    pudu_screen_show(commit, (uint32_t)(length + lead));
    lead = 0;
  }
}

static void *pudu_screen_programs(void *unused) {
  char *token = NULL;
  long port = strtol(pudu_screen_address, &token, 10);
  (void)unused;
  if (port <= 0 || port > 65535 || *token != ':' || strlen(token + 1) != PUDU_SCREEN_TOKEN) {
    puts("PUDU_LIVE no program address; start this application with `pudu ios run --live` or `pudu android run --live`");
    return NULL;
  }
  for (;;) {
    int program = pudu_screen_connect((uint16_t)port);
    if (program >= 0) {
      if (pudu_screen_write(program, token + 1, PUDU_SCREEN_TOKEN)) pudu_screen_follow(program);
      pudu_screen_report_to(-1);
      close(program);
    }
    usleep(PUDU_SCREEN_PAUSE_US);
  }
}

/* Sends the event the host last answered; dropped while no program listens. */
static void pudu_screen_report(uint64_t raw) {
  const char *text = pudu_ui_event_text();
  uint32_t count = pudu_ui_event_word_count(), size = (uint32_t)strlen(text);
  uint8_t *event = malloc(20 + (size_t)count * 4 + size);
  if (event == NULL) return;
  pudu_screen_put(event, (uint32_t)raw);
  pudu_screen_put(event + 4, (uint32_t)(raw >> 32));
  pudu_screen_put(event + 8, pudu_ui_event_detail());
  pudu_screen_put(event + 12, count);
  pudu_screen_put(event + 16, size);
  for (uint32_t index = 0; index < count; index++) pudu_screen_put(event + 20 + (size_t)index * 4, pudu_ui_event_word(index));
  memcpy(event + 20 + (size_t)count * 4, text, size);
  pthread_mutex_lock(&pudu_screen_lock);
  if (pudu_screen_program >= 0) pudu_screen_write(pudu_screen_program, event, 20 + (size_t)count * 4 + size);
  pthread_mutex_unlock(&pudu_screen_lock);
  free(event);
}

int pudu_program_run(int argc, char **argv) {
  pthread_t programs;
  (void)argc;
  (void)argv;
  signal(SIGPIPE, SIG_IGN);
  pudu_screen_find();
  if (pthread_create(&programs, NULL, pudu_screen_programs, NULL) != 0) return 1;
  pthread_detach(programs);
  for (;;) {
    uint64_t raw = pudu_ui_wait();
    pudu_screen_report(raw);
    if (raw >> 32 == PUDU_SCREEN_STOPPED) return 0;
  }
}
