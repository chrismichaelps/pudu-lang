#ifndef PUDU_IOS_EVENTS_H
#define PUDU_IOS_EVENTS_H

/* The host's flat C event ring buffer (Layer 0). Controls queue events while
   the main loop runs inside a wait; Pudu takes them one at a time in O(1)
   with zero NSArray/NSNumber boxing, then asks for the text, detail and
   words of the event it was handed. */
#import <Foundation/Foundation.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

/* Event kinds in the high word of an event; they match Std.Mobile.View. */
static const uint64_t PUDU_UI_TAPPED = 1, PUDU_UI_STOPPED = 2, PUDU_UI_CHANGED = 3, PUDU_UI_SWITCHED_ON = 4,
                      PUDU_UI_SWITCHED_OFF = 5, PUDU_UI_REACHED = 8, PUDU_UI_GESTURED = 9, PUDU_UI_CHOSE = 10,
                      PUDU_UI_RESIZED = 11, PUDU_UI_LIFECYCLE = 12, PUDU_UI_PICKED = 13, PUDU_UI_POPPED = 14,
                      PUDU_UI_DISMISSED = 15, PUDU_UI_REFRESHED = 16, PUDU_UI_INSETS = 17,
                      PUDU_UI_FETCHED = 18, PUDU_UI_WOKE = 19, PUDU_UI_MEMORY = 20, PUDU_UI_VALUED = 21,
                      PUDU_UI_COLORED = 22, PUDU_UI_DATED = 23, PUDU_UI_IMAGED = 24,
                      PUDU_UI_OPENED = 25, PUDU_UI_SHARED = 26, PUDU_UI_PASTED = 27,
                      PUDU_UI_KEYCHAIN_VALUE = 72, PUDU_UI_POWER_STATE = 73, PUDU_UI_MEDIA_PICKED = 74, PUDU_UI_ACTED = 75, PUDU_UI_RESTORED = 76, PUDU_UI_SUBMITTED = 77,
                      PUDU_UI_TICK = 60,
                      PUDU_UI_DIRS_EVENT = 61, PUDU_UI_LOCALIZED = 62, PUDU_UI_PREF_VALUE = 63, PUDU_UI_A11Y_STATE = 64,
                      PUDU_UI_KEYBOARD = 65, PUDU_UI_NET_STATE = 66, PUDU_UI_WS_EVENT = 67,
                      PUDU_UI_BIOMETRIC_RESULT = 68, PUDU_UI_NOTIFY_RESULT = 69,
                      PUDU_UI_PERM_STATE = 71,
                      PUDU_UI_PERMISSIONED = 28, PUDU_UI_SELECTED = 29, PUDU_UI_LINKED = 30,
                      PUDU_UI_STORED = 31, PUDU_UI_DESCRIBED = 32, PUDU_UI_NETWORKED = 33,
                      PUDU_UI_LOCATED = 34, PUDU_UI_NOTIFIED = 35, PUDU_UI_AUTHENTICATED = 36,
                      PUDU_UI_BROWSED = 37, PUDU_UI_SPOKE = 38, PUDU_UI_POWERED = 39, PUDU_UI_SENSED = 40,
                      PUDU_UI_IMAGE_PICKED = 41, PUDU_UI_LOADED = 42, PUDU_UI_ENDED = 43, PUDU_UI_BACKED = 44,
                      PUDU_UI_CONTACT_PICKED = 45, PUDU_UI_FILED = 46, PUDU_UI_COMPLETED = 47,
                      PUDU_UI_SENSOR_DATA = 78, PUDU_UI_SCANNED = 79, PUDU_UI_PUSH_TOKEN = 80,
                      PUDU_UI_APP_INFO_EVENT = 81, PUDU_UI_SCREENSHOT = 82, PUDU_UI_CELLULAR_EVENT = 83,
                      PUDU_UI_APPLE_AUTH_EVENT = 84, PUDU_UI_SAVED_TO_LIBRARY = 85,
                      PUDU_UI_IMAGE_EDITED = 86, PUDU_UI_THUMBNAIL_READY = 87, PUDU_UI_HEADING = 88,
                      PUDU_UI_GEOCODED = 89, PUDU_UI_BG_TASK_FIRED = 90, PUDU_UI_INTENT_RESULT = 91,
                      PUDU_UI_CLIP_STATE = 92, PUDU_UI_QUICK_ACTION = 93, PUDU_UI_SPEECH_RESULT = 94,
                      PUDU_UI_GEOFENCE_EVENT = 95, PUDU_UI_BLE_DEVICE = 96, PUDU_UI_NFC_READ = 97,
                      PUDU_UI_IAP_PRODUCTS = 98, PUDU_UI_IAP_PURCHASED = 99,
                      PUDU_UI_AUDIO_RECORDED = 100, PUDU_UI_DIAG_REPORT = 101,
                      PUDU_UI_CONTACTS_LIST = 102, PUDU_UI_CALENDAR_EVENTS = 103,
                      PUDU_UI_LOCALE_INFO = 104, PUDU_UI_FONT_LOADED = 105,
                      PUDU_UI_NET_DETAILS_EVENT = 106, PUDU_UI_TRANSFER_PROGRESS = 107,
                      PUDU_UI_TRANSFER_DONE = 108, PUDU_UI_REMINDERS_LIST = 109,
                      PUDU_UI_PLUGIN_EVENT = 110, PUDU_UI_UNAVAILABLE = 111;

/* Run at the start of each wait, once the program has handled the event it
   was last handed; NULL until a capability needs it. */
static void (*pudu_before_wait)(void);

/* At most this many words travel with one event. */
enum { PUDU_EVENT_WORDS = 4 };

typedef struct {
  uint64_t packed;
  char *text;
  uint32_t detail;
  uint32_t word_count;
  uint32_t words[PUDU_EVENT_WORDS];
} pudu_event_slot;

static pudu_event_slot *pudu_ring;
static uint32_t pudu_ring_cap;
static uint32_t pudu_ring_head;
static uint32_t pudu_ring_count;

static char *pudu_event_text_bytes;
static uint32_t pudu_event_detail_word;
static uint32_t pudu_event_words[PUDU_EVENT_WORDS];
static uint32_t pudu_event_word_total;

static void pudu_ring_grow(void) {
  uint32_t next_cap = pudu_ring_cap < 32 ? 32 : pudu_ring_cap * 2;
  pudu_event_slot *next = (pudu_event_slot *)malloc((size_t)next_cap * sizeof(pudu_event_slot));
  if (next == NULL) abort();
  for (uint32_t i = 0; i < pudu_ring_count; i++) {
    next[i] = pudu_ring[(pudu_ring_head + i) & (pudu_ring_cap - 1)];
  }
  free(pudu_ring);
  pudu_ring = next;
  pudu_ring_cap = next_cap;
  pudu_ring_head = 0;
}

static void pudu_queue_words(uint64_t kind, NSInteger tag, NSString *text, uint32_t detail, NSArray<NSNumber *> *words) {
  if (pudu_ring_count == pudu_ring_cap) pudu_ring_grow();
  uint32_t idx = (pudu_ring_head + pudu_ring_count) & (pudu_ring_cap - 1);
  pudu_event_slot *slot = &pudu_ring[idx];
  slot->packed = (kind << 32) | (uint32_t)tag;
  if (text != nil && text.length > 0) {
    slot->text = strdup(text.UTF8String);
    if (slot->text == NULL) abort();
  } else {
    slot->text = NULL;
  }
  slot->detail = detail;
  uint32_t count = words != nil ? (uint32_t)MIN(words.count, (NSUInteger)PUDU_EVENT_WORDS) : 0;
  slot->word_count = count;
  for (uint32_t i = 0; i < count; i++) slot->words[i] = (uint32_t)words[i].intValue;
  pudu_ring_count++;
}

static void pudu_queue(uint64_t kind, NSInteger tag, NSString *text, uint32_t detail) {
  pudu_queue_words(kind, tag, text, detail, nil);
}

/* Why a request was not served; the codes match Std.Mobile.Unavailable. */
enum { PUDU_REFUSED_UNSUPPORTED = 1, PUDU_REFUSED_NOT_ALLOWED = 2, PUDU_REFUSED_DECLINED = 3 };

/* Answers a request the system cannot serve: its name and subject, and why. */
static void pudu_refuse(NSString *request, uint32_t tag, NSString *subject, uint32_t reason) {
  pudu_queue(PUDU_UI_UNAVAILABLE, tag, [NSString stringWithFormat:@"%@\t%@", request, subject ?: @""], reason);
}

/* Drops queued events of `kind` the program has not read. */
static void pudu_unqueue(uint64_t kind) {
  uint32_t kept = 0;
  uint32_t mask = pudu_ring_cap - 1;
  for (uint32_t i = 0; i < pudu_ring_count; i++) {
    pudu_event_slot slot = pudu_ring[(pudu_ring_head + i) & mask];
    if ((slot.packed >> 32) == kind) {
      free(slot.text);
    } else {
      pudu_ring[(pudu_ring_head + kept) & mask] = slot;
      kept++;
    }
  }
  pudu_ring_count = kept;
}

/* Drops queued events matching `packed` exactly. */
static void pudu_unqueue_exact(uint64_t event) {
  uint32_t kept = 0;
  uint32_t mask = pudu_ring_cap - 1;
  for (uint32_t i = 0; i < pudu_ring_count; i++) {
    pudu_event_slot slot = pudu_ring[(pudu_ring_head + i) & mask];
    if (slot.packed == event) {
      free(slot.text);
    } else {
      pudu_ring[(pudu_ring_head + kept) & mask] = slot;
      kept++;
    }
  }
  pudu_ring_count = kept;
}

static inline BOOL pudu_events_pending(void) { return pudu_ring_count > 0; }

static BOOL pudu_event_pending(uint64_t event) {
  uint32_t mask = pudu_ring_cap - 1;
  for (uint32_t i = 0; i < pudu_ring_count; i++) {
    if (pudu_ring[(pudu_ring_head + i) & mask].packed == event) return YES;
  }
  return NO;
}

/* The list self-test must let queued viewport reports settle before stopping. */
static BOOL pudu_reached_pending(NSInteger tag) {
  return pudu_event_pending((PUDU_UI_REACHED << 32) | (uint32_t)tag);
}

/* The next event; the main loop runs, and controls queue events, until one
   is waiting. */
uint64_t pudu_ui_wait(void) {
  if (pudu_before_wait != NULL) pudu_before_wait();
  while (pudu_ring_count == 0) CFRunLoopRunInMode(kCFRunLoopDefaultMode, 1.0, true);
  pudu_event_slot next = pudu_ring[pudu_ring_head];
  pudu_ring_head = (pudu_ring_head + 1) & (pudu_ring_cap - 1);
  pudu_ring_count--;
  free(pudu_event_text_bytes);
  pudu_event_text_bytes = next.text;
  pudu_event_detail_word = next.detail;
  pudu_event_word_total = next.word_count;
  for (uint32_t i = 0; i < next.word_count; i++) pudu_event_words[i] = next.words[i];
  return next.packed;
}

/* The text the last event carried; valid until the next wait. */
const char *pudu_ui_event_text(void) { return pudu_event_text_bytes != NULL ? pudu_event_text_bytes : ""; }

/* The detail word the last event carried; valid until the next wait. */
uint32_t pudu_ui_event_detail(void) { return pudu_event_detail_word; }

/* How many words the last event carried, and each of them as the bits of a
   signed value; an index past the end reads zero. */
uint32_t pudu_ui_event_word_count(void) { return pudu_event_word_total; }
uint32_t pudu_ui_event_word(uint32_t index) { return index < pudu_event_word_total ? pudu_event_words[index] : 0; }

#endif
