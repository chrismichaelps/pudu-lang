/* The program's end of a live run: the six host functions of a mobile
 * program, answered by the application on the simulator, emulator or device
 * that holds the other end of a local connection. */
#if !defined(_WIN32)
#define _GNU_SOURCE
#define _DARWIN_C_SOURCE
#include <arpa/inet.h>
#include <errno.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <poll.h>
#include <sys/socket.h>
#include <time.h>
#include <unistd.h>
#endif
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

/* The exit status of a program whose screen closed. */
enum { PUDU_LIVE_CLOSED = 75, PUDU_LIVE_STOPPED = 2, PUDU_LIVE_TOKEN = 32, PUDU_LIVE_WORDS = 4096 };

/* How long a connection has to send the whole token. */
enum { PUDU_LIVE_PATIENCE_MS = 1000 };

static void pudu_live_defect(const char *reason) {
  fprintf(stderr, "pudu live: %s\n", reason);
  exit(1);
}

#if defined(_WIN32)

void pudu_live_apply(const void *stream, uint64_t length) {
  (void)stream;
  (void)length;
  pudu_live_defect("a live run is not available on Windows");
}
uint64_t pudu_live_wait(void) {
  pudu_live_defect("a live run is not available on Windows");
  return 0;
}
uint32_t pudu_live_event_detail(void) { return 0; }
uint32_t pudu_live_event_word_count(void) { return 0; }
uint32_t pudu_live_event_word(uint32_t index) { (void)index; return 0; }
const char *pudu_live_event_text(void) { return ""; }

#else

static int pudu_live_connection = -1;
static int pudu_live_closed;
static uint32_t pudu_live_detail, pudu_live_count;
static uint32_t pudu_live_words[PUDU_LIVE_WORDS];
static char *pudu_live_text;

static int pudu_live_read(int from, void *into, size_t length) {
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

static int pudu_live_write(int to, const void *from, size_t length) {
  const uint8_t *at = from;
  while (length > 0) {
#if defined(MSG_NOSIGNAL)
    ssize_t sent = send(to, at, length, MSG_NOSIGNAL);
#else
    ssize_t sent = send(to, at, length, 0);
#endif
    if (sent < 0 && errno == EINTR) continue;
    if (sent <= 0) return 0;
    at += sent;
    length -= (size_t)sent;
  }
  return 1;
}

static uint32_t pudu_live_word(const uint8_t *at) {
  return (uint32_t)at[0] | (uint32_t)at[1] << 8 | (uint32_t)at[2] << 16 | (uint32_t)at[3] << 24;
}

/* Runs after the program's own output was flushed. */
static void pudu_live_leave(void) { _exit(PUDU_LIVE_CLOSED); }

static void pudu_live_lost(void) {
  if (pudu_live_closed) _exit(PUDU_LIVE_CLOSED);
  pudu_live_closed = 1;
  atexit(pudu_live_leave);
}

static int64_t pudu_live_now_ms(void) {
  struct timespec now;
  clock_gettime(CLOCK_MONOTONIC, &now);
  return (int64_t)now.tv_sec * 1000 + now.tv_nsec / 1000000;
}

/* Reads the whole token before one deadline, so a sender that trickles bytes
   cannot hold the accept loop past it. */
static int pudu_live_token(int screen, char *into) {
  const int64_t deadline = pudu_live_now_ms() + PUDU_LIVE_PATIENCE_MS;
  size_t have = 0;
  while (have < PUDU_LIVE_TOKEN) {
    struct pollfd wait = {screen, POLLIN, 0};
    int64_t left = deadline - pudu_live_now_ms();
    if (left <= 0) return 0;
    int ready = poll(&wait, 1, (int)left);
    if (ready < 0 && errno == EINTR) continue;
    if (ready <= 0) return 0;
    ssize_t got = read(screen, into + have, PUDU_LIVE_TOKEN - have);
    if (got < 0 && errno == EINTR) continue;
    if (got <= 0) return 0;
    have += (size_t)got;
  }
  return 1;
}

/* Accepts connections until one sends the token within the patience; any
   other connection is closed. */
static int pudu_live_accept(int listener, const char *token) {
  for (;;) {
    char sent[PUDU_LIVE_TOKEN];
    int on = 1;
    int screen = accept(listener, NULL, NULL);
    if (screen < 0) {
      if (errno == EINTR || errno == ECONNABORTED) continue;
      pudu_live_defect("the screen's connection could not be accepted");
    }
    if (pudu_live_token(screen, sent) && memcmp(sent, token, sizeof sent) == 0) {
      setsockopt(screen, IPPROTO_TCP, TCP_NODELAY, &on, sizeof on);
#if defined(SO_NOSIGPIPE)
      setsockopt(screen, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on);
#endif
      return screen;
    }
    close(screen);
  }
}

/* Waits for the screen on first use. */
static void pudu_live_open(void) {
  struct sockaddr_in address = {0};
  const char *given = getenv("PUDU_LIVE");
  char *token = NULL;
  int on = 1, listener;
  long port = given != NULL ? strtol(given, &token, 10) : 0;
  if (pudu_live_connection >= 0 || pudu_live_closed) return;
  if (port <= 0 || port > 65535 || *token != ':' || strlen(token + 1) != PUDU_LIVE_TOKEN) pudu_live_defect("PUDU_LIVE is not a port and a token");
  listener = socket(AF_INET, SOCK_STREAM, 0);
  if (listener < 0) pudu_live_defect("no socket for the screen");
  setsockopt(listener, SOL_SOCKET, SO_REUSEADDR, &on, sizeof on);
  address.sin_family = AF_INET;
  address.sin_port = htons((uint16_t)port);
  address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
  if (bind(listener, (struct sockaddr *)&address, sizeof address) != 0 || listen(listener, 4) != 0) pudu_live_defect("the screen's port is in use");
  pudu_live_connection = pudu_live_accept(listener, token + 1);
  close(listener);
}

void pudu_live_apply(const void *stream, uint64_t length) {
  uint8_t head[4];
  pudu_live_open();
  if (pudu_live_closed || length == 0) return;
  if (length > UINT32_MAX) pudu_live_defect("a commit is too long");
  for (int at = 0; at < 4; at++) head[at] = (uint8_t)(length >> (8 * at));
  if (!pudu_live_write(pudu_live_connection, head, sizeof head) || !pudu_live_write(pudu_live_connection, stream, (size_t)length)) pudu_live_lost();
}

uint64_t pudu_live_wait(void) {
  uint8_t head[20], word[4];
  uint32_t size;
  pudu_live_open();
  if (pudu_live_closed || !pudu_live_read(pudu_live_connection, head, sizeof head)) goto lost;
  pudu_live_detail = pudu_live_word(head + 8);
  pudu_live_count = pudu_live_word(head + 12);
  size = pudu_live_word(head + 16);
  if (pudu_live_count > PUDU_LIVE_WORDS) pudu_live_defect("the screen sent too many words");
  for (uint32_t index = 0; index < pudu_live_count; index++) {
    if (!pudu_live_read(pudu_live_connection, word, sizeof word)) goto lost;
    pudu_live_words[index] = pudu_live_word(word);
  }
  free(pudu_live_text);
  pudu_live_text = malloc((size_t)size + 1);
  if (pudu_live_text == NULL) pudu_live_defect("no memory for an event's text");
  if (!pudu_live_read(pudu_live_connection, pudu_live_text, size)) goto lost;
  pudu_live_text[size] = '\0';
  return (uint64_t)pudu_live_word(head) | (uint64_t)pudu_live_word(head + 4) << 32;
lost:
  pudu_live_lost();
  pudu_live_detail = pudu_live_count = 0;
  return (uint64_t)PUDU_LIVE_STOPPED << 32;
}

/* What the last event carried; valid until the next wait. */
uint32_t pudu_live_event_detail(void) { return pudu_live_detail; }
uint32_t pudu_live_event_word_count(void) { return pudu_live_count; }
uint32_t pudu_live_event_word(uint32_t index) { return index < pudu_live_count ? pudu_live_words[index] : 0; }
const char *pudu_live_event_text(void) { return pudu_live_text != NULL ? pudu_live_text : ""; }

#endif
