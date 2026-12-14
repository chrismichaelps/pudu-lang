#ifndef PUDU_ANDROID_KINDS_H
#define PUDU_ANDROID_KINDS_H

/* The view stream's instruction codes and control kinds, and what each kind
   accepts on Android. An instruction a kind has no entry for is refused by
   the host, as on iOS. */
#include <jni.h>
#include <stdint.h>
#include "pudu_android_controls.h"
#include "pudu_android_list.h"
#include "pudu_android_values.h"

/* Instruction codes and control kinds; they match Std.Mobile.Stream. */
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
       PUDU_UI_NET_QUERY = 136, PUDU_UI_WS_OPEN = 137, PUDU_UI_WS_SEND = 138, PUDU_UI_WS_CLOSE = 139,
       PUDU_UI_BIOMETRIC = 140, PUDU_UI_NOTIFY = 141, PUDU_UI_SCREEN_CFG = 142, PUDU_UI_BLUR = 143,
       PUDU_UI_PERM_QUERY = 144,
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

typedef struct {
  jobject (*make)(JNIEnv *);
  void (*text)(JNIEnv *, jobject, jstring);
  void (*hint)(JNIEnv *, jobject, jstring);
  void (*state)(JNIEnv *, jobject, uint32_t);
  /* The group a placement puts children in; a list places into its rows. */
  jobject (*children)(JNIEnv *, jobject);
  void (*fill)(JNIEnv *, jobject, jstring);
  void (*press)(JNIEnv *, jobject);
  jstring (*shown)(JNIEnv *, jobject);
  /* Text color and size; a kind without them refuses COLOR and STYLE. */
  void (*paint)(JNIEnv *, jobject, jint);
  void (*style)(JNIEnv *, jobject, uint32_t);
  /* Whether the kind takes Ink without a COLOR; buttons follow the accent. */
  int inked;
  /* VALUE, BOUNDS and OPTIONS; a kind without one refuses that instruction. */
  void (*number)(JNIEnv *, jobject, uint32_t);
  void (*bounds)(JNIEnv *, jobject, int32_t, int32_t, int32_t);
  void (*options)(JNIEnv *, jobject, jobjectArray);
  /* What the controls self-test does to the kind. */
  void (*drive)(JNIEnv *, jobject);
  /* A list's children are its window rows; a choosing kind bounds VALUE by its options. */
  int listed, choosing;
} pudu_kind;

static jobject pudu_no_list(JNIEnv *env) { (void)env; return NULL; }
static jobject pudu_make_image(JNIEnv *env) { return pudu_bridge_object(env, "image", "()Landroid/widget/ImageView;"); }
static jobject pudu_make_canvas(JNIEnv *env) { return pudu_bridge_object(env, "canvas", "()Landroid/view/View;"); }
static jobject pudu_make_web(JNIEnv *env) { return pudu_bridge_object(env, "web", "()Landroid/webkit/WebView;"); }
static jobject pudu_make_video(JNIEnv *env) { return pudu_bridge_object(env, "video", "()Landroid/widget/VideoView;"); }
static jobject pudu_make_custom(JNIEnv *env) { return pudu_bridge_object(env, "customView", "()Landroid/view/View;"); }
static void pudu_text_area_drive(JNIEnv *env, jobject view) {
  jstring notes = (*env)->NewStringUTF(env, "Notes");
  pudu_field_fill(env, view, notes);
  (*env)->DeleteLocalRef(env, notes);
}
static void pudu_search_drive(JNIEnv *env, jobject view) {
  jstring typed = (*env)->NewStringUTF(env, "pudu");
  pudu_field_fill(env, view, typed);
  (*env)->DeleteLocalRef(env, typed);
}

static const pudu_kind pudu_kind_table[PUDU_UI_KINDS] = {
  [PUDU_UI_LABEL] = { .make = pudu_make_label, .text = pudu_view_text, .shown = pudu_label_shown, .paint = pudu_view_paint,
                      .style = pudu_view_style, .inked = 1 },
  [PUDU_UI_BUTTON] = { .make = pudu_make_button, .text = pudu_view_text, .press = pudu_button_press, .paint = pudu_view_paint,
                       .style = pudu_view_style },
  [PUDU_UI_COLUMN] = { .make = pudu_make_column, .children = pudu_itself },
  [PUDU_UI_ROW] = { .make = pudu_make_row, .children = pudu_itself },
  [PUDU_UI_FIELD] = { .make = pudu_make_field, .text = pudu_view_text, .hint = pudu_field_hint, .fill = pudu_field_fill,
                      .paint = pudu_view_paint, .style = pudu_view_style, .inked = 1 },
  [PUDU_UI_TOGGLE] = { .make = pudu_make_toggle, .text = pudu_view_text, .state = pudu_toggle_state, .fill = pudu_toggle_fill,
                       .paint = pudu_view_paint, .style = pudu_view_style, .inked = 1 },
  [PUDU_UI_SCROLL] = { .make = pudu_make_scroll, .children = pudu_inner_column },
  [PUDU_UI_LIST] = { .make = pudu_no_list, .listed = 1 },
  [PUDU_UI_MATERIAL] = { .make = pudu_make_material, .children = pudu_inner_column },
  [PUDU_UI_PROGRESS] = { .make = pudu_make_progress, .number = pudu_progress_value },
  [PUDU_UI_ACTIVITY] = { .make = pudu_make_activity, .state = pudu_activity_state },
  [PUDU_UI_SLIDER] = { .make = pudu_make_slider, .number = pudu_slider_number, .bounds = pudu_slider_bounds, .drive = pudu_slider_drive },
  [PUDU_UI_STEPPER] = { .make = pudu_make_stepper, .number = pudu_stepper_number, .bounds = pudu_stepper_bounds, .drive = pudu_stepper_drive },
  [PUDU_UI_SEGMENTS] = { .make = pudu_make_segments, .number = pudu_choice_number, .options = pudu_choice_options,
                         .drive = pudu_choice_drive, .choosing = 1 },
  [PUDU_UI_WHEEL] = { .make = pudu_make_wheel, .number = pudu_choice_number, .options = pudu_choice_options,
                      .drive = pudu_choice_drive, .choosing = 1 },
  [PUDU_UI_DATE] = { .make = pudu_make_date, .drive = pudu_date_drive },
  [PUDU_UI_TEXT_AREA] = { .make = pudu_make_text_area, .text = pudu_view_text, .fill = pudu_field_fill, .paint = pudu_view_paint,
                          .style = pudu_view_style, .inked = 1, .drive = pudu_text_area_drive },
  [PUDU_UI_SEARCH] = { .make = pudu_make_search, .text = pudu_view_text, .hint = pudu_field_hint, .fill = pudu_field_fill,
                       .paint = pudu_view_paint, .style = pudu_view_style, .inked = 1, .drive = pudu_search_drive },
  [PUDU_UI_SYMBOL] = { .make = pudu_make_symbol, .text = pudu_symbol_text, .paint = pudu_symbol_paint },
  [PUDU_UI_PAGES] = { .make = pudu_make_pages, .number = pudu_pages_number, .drive = pudu_pages_drive },
  [PUDU_UI_WELL] = { .make = pudu_make_well, .number = pudu_well_number, .drive = pudu_well_drive },
  [PUDU_UI_IMAGE] = { .make = pudu_make_image },
  [PUDU_UI_CANVAS] = { .make = pudu_make_canvas },
  [PUDU_UI_WEB] = { .make = pudu_make_web },
  [PUDU_UI_VIDEO] = { .make = pudu_make_video },
  [PUDU_UI_CUSTOM] = { .make = pudu_make_custom },
};

#endif
