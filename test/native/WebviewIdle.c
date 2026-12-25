/* A page idles while its window is hidden or minimised, runs again when shown,
   and keeps running where the window asks for it: the timers and animation
   frames it ran in each state are read back by evaluation. Runs on whichever
   adapter it is linked with. */
#include "pudu_webview.h"
#include "pudu_webview_records.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifdef _WIN32
#include <windows.h>
static int64_t now_ms(void) { return (int64_t)GetTickCount64(); }
#else
#include <time.h>
static int64_t now_ms(void) {
  struct timespec now;
  clock_gettime(CLOCK_MONOTONIC, &now);
  return (int64_t)now.tv_sec * 1000 + now.tv_nsec / 1000000;
}
#endif

/* How long a state settles before it is measured, and how long it is measured. */
#define SETTLE_MS 2000
#define MEASURE_MS 3000
#define ANSWER_MS 10000
/* An idle page runs at most this fraction of the timers it runs when active. */
#define IDLE_FRACTION 8

static const char *PAGE =
    "<html><body><p id='mark'>0</p><script>"
    "window.timers=0;window.frames_=0;"
    "setInterval(function(){timers++;var end=performance.now()+2;while(performance.now()<end);},10);"
    "(function frame(){frames_++;mark.textContent=frames_;requestAnimationFrame(frame)})();"
    "</script></body></html>";

typedef struct { long timers, frames; } counts;

static int32_t apply(const char *const *fields, int count) {
  pudu_buffer buffer = {0};
  for (int i = 0; i < count; i++) pudu_buffer_text(&buffer, fields[i]);
  pudu_buffer_end(&buffer);
  int32_t status = pudu_webview_send(buffer.data, buffer.length);
  free(buffer.data);
  return status;
}

static int send(const char *const *fields, int count) {
  int32_t status = apply(fields, count);
  if (status == PUDU_WEBVIEW_DONE) return 1;
  uint8_t reason[512] = {0};
  pudu_webview_failure(reason, sizeof reason - 1);
  fprintf(stderr, "%s %s refused (%d): %s\n", fields[0], fields[2], status, reason);
  return 0;
}

/* Pumps for a while, or until the evaluation called `key` answers. */
static int pump(int64_t milliseconds, const char *key, counts *answer) {
  for (int64_t expires = now_ms() + milliseconds; now_ms() < expires;) {
    if (pudu_webview_pump(50) < 0) return 0;
    int64_t size = pudu_webview_events(NULL, 0);
    if (size <= 0) continue;
    uint8_t *events = malloc((size_t)size);
    size_t at = 0;
    pudu_field fields[PUDU_RECORD_FIELDS];
    int count, found = 0;
    if (events != NULL && pudu_webview_events(events, (size_t)size) == size) {
      while ((count = pudu_record_next(events, (size_t)size, &at, fields, PUDU_RECORD_FIELDS)) > 0) {
        if (key == NULL || count != 5 || !pudu_field_is(fields[0], "eval") || !pudu_field_is(fields[2], key)) continue;
        char text[64] = {0};
        snprintf(text, sizeof text, "%.*s", (int)fields[4].length, (const char *)fields[4].data);
        found = sscanf(text, "%ld", &answer->timers) == 1;
        answer->frames = answer->timers % 1000000;
        answer->timers /= 1000000;
      }
    }
    free(events);
    if (found) return 1;
  }
  return key == NULL;
}

static int read_counts(counts *answer) {
  static int serial;
  char key[32];
  snprintf(key, sizeof key, "count-%d", ++serial);
  const char *evaluate[] = {"view", "2", "eval", key, "window.timers*1000000+window.frames_"};
  return send(evaluate, 5) && pump(ANSWER_MS, key, answer);
}

static int measure(const char *state, counts *ran) {
  counts before = {0, 0}, after = {0, 0};
  if (!pump(SETTLE_MS, NULL, NULL) || !read_counts(&before) || !pump(MEASURE_MS, NULL, NULL) || !read_counts(&after)) {
    fprintf(stderr, "%s: the page did not answer\n", state);
    return 0;
  }
  ran->timers = after.timers - before.timers;
  ran->frames = after.frames - before.frames;
  printf("%-10s %5ld timers %5ld frames in %d ms\n", state, ran->timers, ran->frames, MEASURE_MS);
  fflush(stdout);
  return 1;
}

static int check(const char *claim, int holds) {
  printf("%s %s\n", holds ? "ok  " : "FAIL", claim);
  return !holds;
}

static int window(const char *verb) {
  const char *fields[] = {"window", "1", verb};
  return send(fields, 3);
}

int main(void) {
  const char *open[] = {"window", "1", "open", "Idle", "480", "320", "1"};
  const char *create[] = {"view", "2", "create", "1", "0", "0", "480", "320", "1"};
  const char *page[] = {"view", "2", "html", PAGE};
  const char *realize[] = {"view", "2", "realize"};
  if (!send(open, 7) || !send(create, 9) || !send(page, 4) || !send(realize, 3) || !window("show")) return 1;
  counts shown, hidden, back, minimized;
  if (!measure("shown", &shown) || !window("hide") || !measure("hidden", &hidden) ||
      !window("show") || !measure("shown", &back) || !window("minimize") || !measure("minimized", &minimized) ||
      !window("unminimize")) {
    return 1;
  }
  int failed = 0;
  failed += check("the page runs while shown", shown.timers > IDLE_FRACTION);
  failed += check("a hidden page idles", hidden.timers <= shown.timers / IDLE_FRACTION && hidden.frames <= 1);
  failed += check("a page shown again runs", back.timers > shown.timers / IDLE_FRACTION);
  failed += check("a minimised page idles", minimized.timers <= shown.timers / IDLE_FRACTION && minimized.frames <= 1);
  const char *keep[] = {"window", "1", "keep-active", "1"}, *drop[] = {"window", "1", "keep-active", "0"};
  int32_t kept = apply(keep, 4);
  if (kept == PUDU_WEBVIEW_UNSUPPORTED) {
    printf("keeping a hidden page active is not provided here\n");
    return failed != 0;
  }
  counts active, idle;
  if (kept != PUDU_WEBVIEW_DONE || !window("hide") || !measure("kept", &active) || !send(drop, 4) || !window("show") ||
      !window("hide") || !measure("released", &idle)) {
    return 1;
  }
  failed += check("a hidden page keeps running when asked", active.timers > shown.timers / IDLE_FRACTION);
  failed += check("it idles once released", idle.timers <= shown.timers / IDLE_FRACTION);
  return failed != 0;
}
