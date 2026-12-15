#ifndef PUDU_IOS_NODES_H
#define PUDU_IOS_NODES_H

/* The view stream's codes and the host's flat C node arena (Layer 1).
   Instruction codes and control kinds match Std.Mobile.Stream. Every live
   node occupies a contiguous C struct slot indexed by node id, holding a
   retained CFTypeRef (bridged without ARC retain/release on read), unboxed
   kind/paint/style/flags, and an FNV-1a text hash for O(1) no-op dedup. */
#import <UIKit/UIKit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "pudu_ios_stream.h"
#include "pudu_ios_theme.h"

enum { PUDU_UI_CREATE = 1, PUDU_UI_TEXT = 2, PUDU_UI_APPEND = 3, PUDU_UI_ROOT = 4, PUDU_UI_TAG = 5, PUDU_UI_RESET = 6,
       PUDU_UI_STATE = 7, PUDU_UI_HINT = 8, PUDU_UI_NAME = 9, PUDU_UI_INSERT = 10, PUDU_UI_REMOVE = 11, PUDU_UI_MOVE = 12,
       PUDU_UI_THEME = 20, PUDU_UI_APPEARANCE = 21, PUDU_UI_STYLE = 22, PUDU_UI_COLOR = 23, PUDU_UI_RANGE = 24,
       PUDU_UI_COLUMNS = 25, PUDU_UI_MATERIAL_SET = 26, PUDU_UI_GESTURES = 27,
       PUDU_UI_ALERT = 28, PUDU_UI_VALUE = 29, PUDU_UI_HAPTIC = 30, PUDU_UI_TRAITS = 31, PUDU_UI_ACCESS_HINT = 32,
       PUDU_UI_ACCESS_VALUE = 33, PUDU_UI_MENU = 34, PUDU_UI_ANIMATE = 35, PUDU_UI_NAVIGATE = 36, PUDU_UI_REFRESH = 37,
       PUDU_UI_FETCH = 38, PUDU_UI_CANCEL = 39, PUDU_UI_WAKE = 40, PUDU_UI_BOUNDS = 41, PUDU_UI_OPTIONS = 42,
       PUDU_UI_COUNT = 43, PUDU_UI_MOMENT = 44, PUDU_UI_SOURCE = 45, PUDU_UI_OPEN = 46,
       PUDU_UI_SHARE = 47, PUDU_UI_COPY = 48, PUDU_UI_PASTE = 49, PUDU_UI_STATUS = 50,
       PUDU_UI_KEYCHAIN = 145, PUDU_UI_POWER_QUERY = 146, PUDU_UI_MEDIA_PICK = 147, PUDU_UI_ACTIONS = 148, PUDU_UI_FOLLOW = 149, PUDU_UI_KEEP = 150, PUDU_UI_IMMERSIVE = 151,
       PUDU_UI_FRAME = 120,
       PUDU_UI_TRANSFORM = 121, PUDU_UI_OPACITY = 122,
       PUDU_UI_BOX = 123,
       PUDU_UI_LAYOUT = 124,
       PUDU_UI_DRAW = 125,
       PUDU_UI_FOCUS = 126, PUDU_UI_SCROLL_TO = 127,
       PUDU_UI_TOAST = 128,
       PUDU_UI_DIRS = 129, PUDU_UI_LOCALE = 130, PUDU_UI_FONT = 131, PUDU_UI_PREF = 132,
       PUDU_UI_INPUT_MODE = 133, PUDU_UI_ANNOUNCE = 134, PUDU_UI_A11Y_QUERY = 135,
       PUDU_UI_NET_QUERY = 136, PUDU_UI_WS_OPEN = 137, PUDU_UI_WS_SEND = 138, PUDU_UI_WS_CLOSE = 139, PUDU_UI_BIOMETRIC = 140,
       PUDU_UI_NOTIFY = 141, PUDU_UI_SCREEN_CFG = 142, PUDU_UI_BLUR = 143, PUDU_UI_PERM_QUERY = 144,
       PUDU_UI_PERMISSIONS = 51, PUDU_UI_PERMISSION = 52, PUDU_UI_SETTINGS = 53, PUDU_UI_TABS = 54,
       PUDU_UI_STORE_READ = 55, PUDU_UI_STORE_WRITE = 56, PUDU_UI_STORE_REMOVE = 57,
       PUDU_UI_DEVICE = 58, PUDU_UI_NETWORK = 59, PUDU_UI_AWAKE = 60, PUDU_UI_LOCATE = 61,
       PUDU_UI_TRACK = 62, PUDU_UI_SCHEDULE_NOTE = 63, PUDU_UI_UNNOTIFY = 64,
       PUDU_UI_AUTHENTICATE = 65, PUDU_UI_BROWSE = 66, PUDU_UI_SPEAK = 67, PUDU_UI_HUSH = 68, PUDU_UI_BATTERY = 69,
       PUDU_UI_BRIGHTNESS = 70, PUDU_UI_ORIENTATION = 71, PUDU_UI_SENSE = 72, PUDU_UI_PICK_IMAGE = 73, PUDU_UI_LOAD = 74,
       PUDU_UI_MEDIA = 75, PUDU_UI_AUDIO = 76, PUDU_UI_DISMISS_KEYBOARD = 77, PUDU_UI_BACK = 78, PUDU_UI_PICK_CONTACT = 79,
       PUDU_UI_PICK_DOCUMENT = 80, PUDU_UI_TAKE_PHOTO = 81, PUDU_UI_RECORD = 82, PUDU_UI_BADGE = 83, PUDU_UI_SECURE = 84,
       PUDU_UI_BRIEF_TOAST = 85, PUDU_UI_SHARE_FILE = 86, PUDU_UI_REVIEW = 87, PUDU_UI_ADD_EVENT = 88, PUDU_UI_COMPOSE_MAIL = 89,
       PUDU_UI_COMPOSE_MESSAGE = 90, PUDU_UI_HIT_SLOP = 152, PUDU_UI_PREFETCH_IMAGE = 153,
       PUDU_UI_IMAGE_TINT = 154, PUDU_UI_VIBRATE = 155, PUDU_UI_PRINT_HTML = 156,
       PUDU_UI_SENSOR_WATCH = 157, PUDU_UI_SCAN_CODE = 158, PUDU_UI_REGISTER_PUSH = 159,
       PUDU_UI_GRADIENT = 160, PUDU_UI_SCROLL_CONFIG = 161, PUDU_UI_MAP_REGION = 162,
       PUDU_UI_MEDIA_SEEK = 163, PUDU_UI_MEDIA_VOLUME = 164,
       PUDU_UI_APP_INFO = 165, PUDU_UI_SCREEN_CAPTURE = 166, PUDU_UI_CELLULAR = 167,
       PUDU_UI_SYSTEM_UI = 168, PUDU_UI_SPLASH_HIDE = 169, PUDU_UI_APPLE_AUTH = 170,
       PUDU_UI_SAVE_TO_LIBRARY = 171, PUDU_UI_IMAGE_EDIT = 172, PUDU_UI_VIDEO_THUMB = 173,
       PUDU_UI_WATCH_HEADING = 174, PUDU_UI_GEOCODE = 175, PUDU_UI_REVERSE_GEOCODE = 176,
       PUDU_UI_BG_TASK = 177, PUDU_UI_LAUNCH_INTENT = 178, PUDU_UI_CLIP_QUERY = 179,
       PUDU_UI_CLIP_SET_IMAGE = 180, PUDU_UI_TORCH = 181, PUDU_UI_QUICK_ACTIONS = 182,
       PUDU_UI_SPEECH_LISTEN = 183, PUDU_UI_GEOFENCE = 184, PUDU_UI_BLE_SCAN = 185,
       PUDU_UI_NFC_SCAN = 186, PUDU_UI_IAP_QUERY = 187, PUDU_UI_IAP_PURCHASE = 188,
       PUDU_UI_IAP_RESTORE = 189, PUDU_UI_AUDIO_SESSION = 190, PUDU_UI_AUDIO_RECORD = 191,
       PUDU_UI_DIAG_QUERY = 192, PUDU_UI_LIVE_PROGRESS = 193,
       PUDU_UI_KEEP_AWAKE = 194, PUDU_UI_CONTACTS_QUERY = 195, PUDU_UI_CONTACTS_ADD = 196, PUDU_UI_CONTACTS_DELETE = 197,
       PUDU_UI_CALENDAR_QUERY = 198, PUDU_UI_CALENDAR_DELETE = 199, PUDU_UI_HAPTIC_PLAY = 200,
       PUDU_UI_LOCALE_QUERY = 201, PUDU_UI_FONT_LOAD = 202,
       PUDU_UI_NET_DETAILS = 203, PUDU_UI_DOWNLOAD_FILE = 204, PUDU_UI_UPLOAD_FILE = 205,
       PUDU_UI_REMINDERS_QUERY = 206, PUDU_UI_REMINDERS_ADD = 207, PUDU_UI_REMINDERS_COMPLETE = 208,
       PUDU_UI_PLUGIN_CALL = 209, PUDU_UI_CUSTOM_PROP = 210,
       PUDU_UI_TEXT_FLOW = 211, PUDU_UI_SCROLL_COVER = 212,
       PUDU_UI_INSTRUCTIONS = 213 };
enum { PUDU_UI_LABEL = 1, PUDU_UI_BUTTON = 2, PUDU_UI_COLUMN = 3, PUDU_UI_ROW = 4, PUDU_UI_FIELD = 5, PUDU_UI_TOGGLE = 6,
       PUDU_UI_SCROLL = 7, PUDU_UI_LIST = 8, PUDU_UI_MATERIAL = 9, PUDU_UI_PROGRESS = 10, PUDU_UI_ACTIVITY = 11,
       PUDU_UI_SLIDER = 12, PUDU_UI_STEPPER = 13, PUDU_UI_SEGMENTS = 14, PUDU_UI_WHEEL = 15, PUDU_UI_DATE = 16,
       PUDU_UI_TEXT_AREA = 17, PUDU_UI_SEARCH = 18, PUDU_UI_SYMBOL = 19, PUDU_UI_PAGES = 20, PUDU_UI_WELL = 21,
       PUDU_UI_IMAGE = 22, PUDU_UI_CANVAS = 30, PUDU_UI_WEB = 23, PUDU_UI_VIDEO = 24, PUDU_UI_CUSTOM = 25, PUDU_UI_KINDS = 31 };

enum {
  PUDU_SLOT_HAS_TEXT = 1u << 0,
  PUDU_SLOT_HAS_STATE = 1u << 1,
};

typedef struct {
  CFTypeRef view;
  uint32_t kind;
  uint32_t paint;
  uint32_t style_code;
  uint32_t state_val;
  uint32_t flags;
  uint32_t text_len;
  uint64_t text_hash;
} pudu_node_slot;

static pudu_node_slot *pudu_arena;
static uint32_t pudu_arena_cap;
static uint32_t pudu_arena_high;
static uint32_t pudu_arena_live;

/* 64-bit FNV-1a hash for O(1) text deduplication before NSString allocation. */
static inline uint64_t pudu_fnv1a(const uint8_t *bytes, uint32_t count) {
  uint64_t hash = 14695981039346656037ULL;
  for (uint32_t i = 0; i < count; i++) {
    hash ^= (uint64_t)bytes[i];
    hash *= 1099511628211ULL;
  }
  return hash;
}

static void pudu_arena_ensure(uint32_t node) {
  if (node < pudu_arena_cap) return;
  uint32_t next = pudu_arena_cap < 64 ? 64 : pudu_arena_cap;
  while (next <= node) next *= 2;
  pudu_node_slot *grown = (pudu_node_slot *)realloc(pudu_arena, (size_t)next * sizeof(pudu_node_slot));
  if (grown == NULL) abort();
  for (uint32_t i = pudu_arena_cap; i < next; i++) {
    grown[i].view = NULL;
    grown[i].kind = 0;
    grown[i].paint = PUDU_ROLE_DEFAULT;
    grown[i].style_code = 0;
    grown[i].state_val = 0;
    grown[i].flags = 0;
    grown[i].text_len = 0;
    grown[i].text_hash = 0;
  }
  pudu_arena = grown;
  pudu_arena_cap = next;
}

static inline void pudu_arena_set(uint32_t node, UIView *view, uint32_t kind) {
  pudu_arena_ensure(node);
  pudu_node_slot *slot = &pudu_arena[node];
  if (slot->view != NULL) {
    CFRelease(slot->view);
  } else {
    pudu_arena_live++;
  }
  slot->view = CFBridgingRetain(view);
  slot->kind = kind;
  slot->paint = PUDU_ROLE_DEFAULT;
  slot->style_code = 0;
  slot->state_val = 0;
  slot->flags = 0;
  slot->text_len = 0;
  slot->text_hash = 0;
  if (node + 1 > pudu_arena_high) pudu_arena_high = node + 1;
}

static inline void pudu_arena_clear(uint32_t node) {
  if (node >= pudu_arena_cap) return;
  pudu_node_slot *slot = &pudu_arena[node];
  if (slot->view != NULL) {
    CFRelease(slot->view);
    slot->view = NULL;
    if (pudu_arena_live > 0) pudu_arena_live--;
  }
  slot->kind = 0;
  slot->paint = PUDU_ROLE_DEFAULT;
  slot->style_code = 0;
  slot->state_val = 0;
  slot->flags = 0;
  slot->text_len = 0;
  slot->text_hash = 0;
}

static void pudu_arena_reset(void) {
  for (uint32_t i = 0; i < pudu_arena_high; i++) {
    if (pudu_arena[i].view != NULL) {
      CFRelease(pudu_arena[i].view);
      pudu_arena[i].view = NULL;
    }
    pudu_arena[i].kind = 0;
    pudu_arena[i].paint = PUDU_ROLE_DEFAULT;
    pudu_arena[i].style_code = 0;
    pudu_arena[i].state_val = 0;
    pudu_arena[i].flags = 0;
    pudu_arena[i].text_len = 0;
    pudu_arena[i].text_hash = 0;
  }
  pudu_arena_high = 0;
  pudu_arena_live = 0;
}

static inline UIView *pudu_node_view(uint32_t node) {
  return (__bridge UIView *)pudu_arena[node].view;
}

/* The node id an instruction names, refused before the node exists. */
static inline uint32_t pudu_node_id(pudu_reader *reader) {
  uint32_t node = pudu_word(reader);
  if (node >= pudu_arena_high || pudu_arena[node].view == NULL) pudu_stream_defect("named node before creating it:", node);
  return node;
}

/* Whether a node scrolls by itself, and so fills the area it is placed in. */
static inline BOOL pudu_node_scrolls(uint32_t node) {
  uint32_t kind = pudu_arena[node].kind;
  return kind == PUDU_UI_SCROLL || kind == PUDU_UI_LIST;
}

/* On-demand snapshots used only by self-tests, never on the render hot path. */
static NSArray *pudu_nodes_snapshot(void) {
  NSMutableArray *out = [NSMutableArray arrayWithCapacity:pudu_arena_high];
  for (uint32_t i = 0; i < pudu_arena_high; i++) {
    [out addObject:pudu_arena[i].view != NULL ? (__bridge UIView *)pudu_arena[i].view : (id)[NSNull null]];
  }
  return out;
}

static NSArray<NSNumber *> *pudu_kinds_snapshot(void) {
  NSMutableArray<NSNumber *> *out = [NSMutableArray arrayWithCapacity:pudu_arena_high];
  for (uint32_t i = 0; i < pudu_arena_high; i++) {
    [out addObject:@(pudu_arena[i].kind)];
  }
  return out;
}

#endif
