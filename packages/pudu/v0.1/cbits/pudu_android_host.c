/* The Android host: the shared library's half of a Pudu application. The
   program runs on its own thread; each commit it applies is posted to the
   main thread, decoded there against the node table, and the program waits
   until it is shown. Instructions mean what they mean to the iOS host; a
   stream that names something the host does not know is a defect in the
   program that wrote it, reported and fatal. */
#include <android/log.h>
#include <jni.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include "pudu_program.h"
#include "pudu_android_events.h"
#include "pudu_android_jni.h"
#include "pudu_android_kinds.h"
#include "pudu_android_list.h"
#include "pudu_android_theme.h"
#include "pudu_android_nodes.h"
#include "pudu_android_capabilities.h"
#include "pudu_android_routes.h"
#include "pudu_android_services.h"
#include "pudu_android_java.h"


static void pudu_do_create(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_word(reader), kind = pudu_word(reader);
  const pudu_kind *made = pudu_kind_of(kind);
  jobject view;
  pudu_grow(node);
  if (pudu_nodes[node] != NULL) pudu_stream_defect("created a node that already exists:", node);
  view = made->listed ? pudu_make_list(env, node) : made->make(env);
  pudu_nodes[node] = (*env)->NewGlobalRef(env, view);
  pudu_kinds[node] = kind;
  pudu_paints[node] = PUDU_ROLE_DEFAULT;
  if (made->listed) pudu_stores[node] = pudu_rows_new();
  pudu_paint(env, node);
}

static void pudu_do_text(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  jstring text = pudu_text(env, reader);
  if (pudu_node_kind(node)->text == NULL) pudu_stream_defect("set text on a node that shows none:", node);
  pudu_node_kind(node)->text(env, pudu_nodes[node], text);
}

static void pudu_do_hint(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  jstring hint = pudu_text(env, reader);
  if (pudu_node_kind(node)->hint == NULL) pudu_stream_defect("set a hint on a node that takes none:", node);
  pudu_node_kind(node)->hint(env, pudu_nodes[node], hint);
}

static void pudu_do_state(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), state = pudu_word(reader);
  if (pudu_node_kind(node)->state == NULL) pudu_stream_defect("set state on a node that has none:", node);
  pudu_node_kind(node)->state(env, pudu_nodes[node], state);
}

static void pudu_do_name(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  pudu_call(env, pudu_nodes[node], "setContentDescription", "(Ljava/lang/CharSequence;)V", pudu_text(env, reader));
}

static void pudu_do_tag(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), tag = pudu_word(reader);
  pudu_bridge(env, "tag", "(Landroid/view/View;I)V", pudu_nodes[node], (jint)tag);
}

/* Detaches a view from whatever group or list window holds it. */
static void pudu_detach(JNIEnv *env, uint32_t node) {
  for (uint32_t list = 0; list < pudu_node_room; list++) {
    if (pudu_stores[list] != NULL) pudu_rows_forget(pudu_stores[list], node);
  }
  pudu_bridge(env, "detach", "(Landroid/view/View;)V", pudu_nodes[node]);
}

/* APPEND, INSERT and MOVE: a child at an index of its group or list window;
   an index past the group's end is refused. APPEND places it last. */
static void pudu_place(JNIEnv *env, pudu_reader *reader, int indexed) {
  uint32_t parent = pudu_node_id(reader), child = pudu_node_id(reader);
  uint32_t index = indexed ? pudu_word(reader) : UINT32_MAX;
  const pudu_kind *kind = pudu_node_kind(parent);
  if (kind->listed) {
    pudu_rows *store = pudu_stores[parent];
    if (indexed && index > store->count) pudu_stream_defect("placed a child past the end of its group at", index);
    pudu_bridge(env, "detach", "(Landroid/view/View;)V", pudu_nodes[child]);
    pudu_rows_place(store, child, indexed ? index : store->count);
    return;
  }
  if (kind->children == NULL) pudu_stream_defect("placed a child in a node that holds nothing:", parent);
  jobject group = kind->children(env, pudu_nodes[parent]);
  jboolean moved = JNI_FALSE;
  jmethodID place = pudu_static(env, pudu_bridge_class, "place", "(Landroid/view/ViewGroup;Landroid/view/View;I)Z");
  moved = (*env)->CallStaticBooleanMethod(env, pudu_bridge_class, place, group, pudu_nodes[child], (jint)(indexed ? index : -1));
  pudu_checked(env, "place");
  if (!moved) pudu_stream_defect("placed a child past the end of its group at", index);
  jmethodID animated = pudu_static(env, pudu_bridge_class, "animated", "(Landroid/view/ViewGroup;)Z");
  if ((*env)->CallStaticBooleanMethod(env, pudu_bridge_class, animated, group)) pudu_motion_pending = 1;
  pudu_checked(env, "animated");
}

/* Detaches a subtree and forgets every node it lists, so a later CREATE may
   reuse those ids. */
static void pudu_do_remove(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), count = pudu_word(reader);
  pudu_detach(env, node);
  for (uint32_t i = 0; i < count; i++) {
    uint32_t gone = pudu_node_id(reader);
    if (pudu_nodes[gone] == pudu_shown_root) pudu_shown_root = NULL;
    (*env)->DeleteGlobalRef(env, pudu_nodes[gone]);
    pudu_nodes[gone] = NULL;
    pudu_kinds[gone] = 0;
    pudu_paints[gone] = PUDU_ROLE_DEFAULT;
    pudu_rows_free(pudu_stores[gone]);
    pudu_stores[gone] = NULL;
  }
}

static void pudu_do_root(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), kind = pudu_kinds[node];
  pudu_shown_root = pudu_nodes[node];
  pudu_bridge(env, "root", "(Landroid/view/View;Z)V", pudu_shown_root, (jboolean)(kind == PUDU_UI_SCROLL || kind == PUDU_UI_LIST));
}

/* Back to the screen a program starts with: nothing shown, the platform's
   own colors and appearance. */
static void pudu_do_reset(JNIEnv *env, pudu_reader *reader) {
  (void)reader;
  pudu_theme_reset();
  pudu_bridge(env, "appearance", "(I)V", (jint)0);
  pudu_bridge(env, "root", "(Landroid/view/View;Z)V", (jobject)NULL, JNI_FALSE);
  pudu_shown_root = NULL;
  for (uint32_t node = 0; node < pudu_node_room; node++) {
    if (pudu_nodes[node] != NULL) (*env)->DeleteGlobalRef(env, pudu_nodes[node]);
    pudu_nodes[node] = NULL;
    pudu_kinds[node] = 0;
    pudu_paints[node] = PUDU_ROLE_DEFAULT;
    pudu_rows_free(pudu_stores[node]);
    pudu_stores[node] = NULL;
  }
  /* The next program may set no theme, and then nothing else paints its ground. */
  pudu_repaint(env);
}

/* Every role's tone in role order: a kind, then a light and a dark color. */
static void pudu_do_theme(JNIEnv *env, pudu_reader *reader) {
  uint32_t count = pudu_word(reader);
  if (count != PUDU_ROLES) pudu_stream_defect("set a theme with role count", count);
  for (uint32_t role = 0; role < PUDU_ROLES; role++) {
    uint32_t tone = pudu_word(reader), light = pudu_word(reader), dark = pudu_word(reader);
    if (tone > PUDU_TONE_FIXED) pudu_stream_defect("used unknown tone kind", tone);
    pudu_role_light[role] = tone == PUDU_TONE_FIXED ? light : pudu_platform_light[role];
    pudu_role_dark[role] = tone == PUDU_TONE_FIXED ? dark : pudu_platform_dark[role];
  }
  pudu_repaint(env);
}

static void pudu_do_appearance(JNIEnv *env, pudu_reader *reader) {
  uint32_t code = pudu_word(reader);
  if (code >= PUDU_APPEARANCES) pudu_stream_defect("asked for unknown appearance", code);
  pudu_appearance = code;
  pudu_bridge(env, "appearance", "(I)V", (jint)code);
  pudu_repaint(env);
}

static void pudu_do_style(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), code = pudu_word(reader);
  if (!pudu_style_known(code)) pudu_stream_defect("used unknown text style on node", node);
  if (pudu_node_kind(node)->style == NULL) pudu_stream_defect("styled a node that shows no text:", node);
  pudu_node_kind(node)->style(env, pudu_nodes[node], code);
}

static void pudu_do_color(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), role = pudu_word(reader);
  if (role >= PUDU_ROLES) pudu_stream_defect("used unknown color role", role);
  if (pudu_node_kind(node)->paint == NULL) pudu_stream_defect("colored a node that shows no text:", node);
  pudu_paints[node] = role;
  pudu_paint(env, node);
}

/* The list a RANGE or COLUMNS names, refused for any other kind. */
static uint32_t pudu_list_node(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  if (pudu_kinds[node] != PUDU_UI_LIST) pudu_stream_defect("shaped a node that is not a list:", node);
  return node;
}

static void pudu_do_range(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_list_node(reader), total = pudu_word(reader), first = pudu_word(reader);
  (void)env;
  pudu_stores[node]->total = total;
  pudu_stores[node]->first = first;
  pudu_stores[node]->stale = 1;
}

static void pudu_do_columns(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_list_node(reader), columns = pudu_word(reader);
  (void)env;
  if (columns == 0) pudu_stream_defect("laid a list in zero columns:", 0);
  pudu_stores[node]->columns = columns;
  pudu_stores[node]->stale = 1;
}


static void pudu_do_net_query(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "netQuery", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_ws_open(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring url = pudu_text(env, reader);
  pudu_bridge(env, "wsOpen", "(ILjava/lang/String;)V", (jint)tag, url);
}

static void pudu_do_ws_send(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring msg = pudu_text(env, reader);
  pudu_bridge(env, "wsSend", "(ILjava/lang/String;)V", (jint)tag, msg);
}

static void pudu_do_ws_close(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t code = pudu_word(reader);
  pudu_bridge(env, "wsClose", "(II)V", (jint)tag, (jint)code);
}

static void pudu_do_biometric(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring reason = pudu_text(env, reader);
  pudu_bridge(env, "biometric", "(ILjava/lang/String;)V", (jint)tag, reason);
}

static void pudu_do_notify(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t delay = pudu_word(reader);
  jstring title = pudu_text(env, reader);
  jstring body = pudu_text(env, reader);
  pudu_bridge(env, "notifyLocal", "(IILjava/lang/String;Ljava/lang/String;)V", (jint)tag, (jint)delay, title, body);
}

static void pudu_do_screen_cfg(JNIEnv *env, pudu_reader *reader) {
  uint32_t awake = pudu_word(reader);
  int32_t bright = (int32_t)pudu_word(reader);
  pudu_bridge(env, "screenCfg", "(ZI)V", (jboolean)(awake != 0), (jint)bright);
}

static void pudu_do_blur(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t style = pudu_word(reader);
  if (style > 4) pudu_stream_defect("used unknown blur style", style);
  pudu_bridge(env, "blur", "(Landroid/view/View;I)V", pudu_nodes[node], (jint)style);
}

static void pudu_do_perm_query(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t kind = pudu_word(reader);
  if (kind > 4) pudu_stream_defect("used unknown permission kind", kind);
  pudu_bridge(env, "permQuery", "(II)V", (jint)tag, (jint)kind);
}

static void pudu_do_append(JNIEnv *env, pudu_reader *reader) { pudu_place(env, reader, 0); }
static void pudu_do_insert(JNIEnv *env, pudu_reader *reader) { pudu_place(env, reader, 1); }

static void pudu_do_frame(JNIEnv *env, pudu_reader *reader) {
  uint32_t active = pudu_word(reader), preferredHz = pudu_word(reader);
  if (active > 1) pudu_stream_defect("set frame pacing active flag to", active);
  if (preferredHz > 240) pudu_stream_defect("set frame pacing refresh rate to", preferredHz);
  if (!active) pudu_unqueue(PUDU_UI_TICK);
  pudu_bridge(env, "frame", "(ZI)V", (jboolean)(active != 0), (jint)preferredHz);
}

static void pudu_do_transform(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  jfloat tx = (jfloat)(int32_t)pudu_word(reader) / 1000.0f;
  jfloat ty = (jfloat)(int32_t)pudu_word(reader) / 1000.0f;
  jfloat sx = (jfloat)(int32_t)pudu_word(reader) / 1000.0f;
  jfloat sy = (jfloat)(int32_t)pudu_word(reader) / 1000.0f;
  jfloat rot = (jfloat)(int32_t)pudu_word(reader) / 1000.0f;
  pudu_bridge(env, "transform", "(Landroid/view/View;FFFFF)V", pudu_nodes[node], tx, ty, sx, sy, rot);
}

static void pudu_do_opacity(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), permille = pudu_word(reader);
  if (permille > 1000) pudu_stream_defect("set opacity above 1000 permille:", permille);
  pudu_bridge(env, "opacity", "(Landroid/view/View;F)V", pudu_nodes[node], (jfloat)permille / 1000.0f);
}

static jint pudu_rgba_to_argb(uint32_t rgba) {
  return (jint)((rgba & 0xFF00FF00u) | ((rgba & 0xFFu) << 16) | ((rgba >> 16) & 0xFFu));
}

static void pudu_do_box(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  jint bgArgb = pudu_rgba_to_argb(pudu_word(reader));
  jfloat radius = (jfloat)pudu_word(reader) / 1000.0f;
  jfloat border = (jfloat)pudu_word(reader) / 1000.0f;
  jint borderArgb = pudu_rgba_to_argb(pudu_word(reader));
  jfloat padH = (jfloat)pudu_word(reader) / 1000.0f;
  jfloat padV = (jfloat)pudu_word(reader) / 1000.0f;
  jfloat elevation = (jfloat)pudu_word(reader) / 1000.0f;
  pudu_bridge(env, "box", "(Landroid/view/View;IFFIFFF)V", pudu_nodes[node], bgArgb, radius, border, borderArgb, padH, padV, elevation);
}

static void pudu_do_layout(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  jfloat width = (jfloat)pudu_word(reader) / 1000.0f;
  jfloat height = (jfloat)pudu_word(reader) / 1000.0f;
  jfloat spacing = (jfloat)pudu_word(reader) / 1000.0f;
  uint32_t align = pudu_word(reader), dist = pudu_word(reader), hidden = pudu_word(reader);
  if (align > 4) pudu_stream_defect("used unknown layout alignment code", align);
  if (dist > 2) pudu_stream_defect("used unknown layout distribution code", dist);
  if (hidden > 1) pudu_stream_defect("set layout hidden flag to", hidden);
  pudu_bridge(env, "layout", "(Landroid/view/View;FFFIIZ)V", pudu_nodes[node], width, height, spacing, (jint)align, (jint)dist, (jboolean)(hidden != 0));
}

static void pudu_do_draw(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), count = pudu_word(reader);
  if (pudu_kinds[node] != PUDU_UI_CANVAS) pudu_stream_defect("drew on a node that is not a canvas:", node);
  if (reader->at + (uint64_t)count * 4 > reader->length) pudu_stream_defect("ended inside canvas draw list of words", count);
  jintArray ops = (*env)->NewIntArray(env, (jsize)count);
  if (ops == NULL) abort();
  if (count > 0) {
    jint *buf = (jint *)malloc((size_t)count * sizeof(jint));
    if (buf == NULL) abort();
    for (uint32_t i = 0; i < count; i++) buf[i] = (jint)pudu_word(reader);
    (*env)->SetIntArrayRegion(env, ops, 0, (jsize)count, buf);
    free(buf);
  }
  pudu_bridge(env, "draw", "(Landroid/view/View;[I)V", pudu_nodes[node], ops);
}

static void pudu_do_focus(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), on = pudu_word(reader);
  if (on > 1) pudu_stream_defect("set focus flag to", on);
  pudu_bridge(env, "focus", "(Landroid/view/View;Z)V", pudu_nodes[node], (jboolean)(on != 0));
}

static void pudu_do_scroll_to(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), target = pudu_word(reader), animated = pudu_word(reader);
  uint32_t kind = pudu_kinds[node];
  if (kind != PUDU_UI_SCROLL && kind != PUDU_UI_LIST) pudu_stream_defect("scrolled a node that does not scroll:", node);
  if (animated > 1) pudu_stream_defect("set scroll animated flag to", animated);
  pudu_bridge(env, "scrollTo", "(Landroid/view/View;ZIZ)V", pudu_nodes[node],
              (jboolean)(kind == PUDU_UI_LIST), (jint)target, (jboolean)(animated != 0));
}

/* SCROLL_COVER: node, milli-points a header hides at the top. */
static void pudu_do_scroll_cover(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), milli = pudu_word(reader);
  uint32_t kind = pudu_kinds[node];
  if (kind != PUDU_UI_SCROLL && kind != PUDU_UI_LIST) pudu_stream_defect("covered a node that does not scroll:", node);
  pudu_bridge(env, "scrollCover", "(Landroid/view/View;F)V", pudu_nodes[node], (jfloat)milli / 1000.0f);
}

static void pudu_do_toast(JNIEnv *env, pudu_reader *reader) {
  uint32_t tone = pudu_word(reader), durationMs = pudu_word(reader);
  jstring message = pudu_text(env, reader);
  if (tone > 3) pudu_stream_defect("used unknown toast tone", tone);
  pudu_bridge(env, "toast", "(IILjava/lang/String;)V", (jint)tone, (jint)durationMs, message);
}

static void pudu_do_dirs(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "dirs", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_locale(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "locale", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_font(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  jfloat sizeSp = (jfloat)pudu_word(reader) / 1000.0f;
  jstring pathOrName = pudu_text(env, reader);
  if (pudu_node_kind(node)->style == NULL) pudu_stream_defect("applied a font to a node that shows no text:", node);
  pudu_bridge(env, "font", "(Landroid/view/View;FLjava/lang/String;)V", pudu_nodes[node], sizeSp, pathOrName);
}

/* TEXT_FLOW: node, most lines (0 for none), ellipsis position, line-breaking
   strictness, break opportunities. */
static void pudu_do_text_flow(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), lines = pudu_word(reader), cut = pudu_word(reader);
  uint32_t strictness = pudu_word(reader), breaks = pudu_word(reader);
  if (pudu_kinds[node] != PUDU_UI_LABEL) pudu_stream_defect("set the text flow of a node that is not a label:", node);
  if (lines > INT32_MAX) pudu_stream_defect("set a line limit past the platform's range:", lines);
  if (cut > 3) pudu_stream_defect("used unknown ellipsis position", cut);
  if (strictness > 3) pudu_stream_defect("used unknown line-breaking strictness", strictness);
  if (breaks > 1) pudu_stream_defect("used unknown break opportunity", breaks);
  pudu_bridge(env, "textFlow", "(Landroid/view/View;IIII)V", pudu_nodes[node], (jint)lines, (jint)cut, (jint)strictness, (jint)breaks);
}

static void pudu_do_pref(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), op = pudu_word(reader);
  jstring key = pudu_text(env, reader), val = pudu_text(env, reader);
  if (op > 2) pudu_stream_defect("used unknown preference operation", op);
  pudu_bridge(env, "pref", "(IILjava/lang/String;Ljava/lang/String;)V", (jint)tag, (jint)op, key, val);
}

static void pudu_do_input_mode(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), kb = pudu_word(reader), ret = pudu_word(reader);
  uint32_t secure = pudu_word(reader), autocap = pudu_word(reader);
  uint32_t correct = pudu_word(reader), limit = pudu_word(reader);
  if (kb > 5) pudu_stream_defect("used unknown keyboard kind", kb);
  if (ret > 5) pudu_stream_defect("used unknown return key kind", ret);
  if (secure > 1) pudu_stream_defect("set secure input flag to", secure);
  if (autocap > 3) pudu_stream_defect("used unknown autocapitalization mode", autocap);
  if (correct > 1) pudu_stream_defect("set autocorrection flag to", correct);
  if (limit > INT32_MAX) pudu_stream_defect("set a length limit past the platform's range:", limit);
  pudu_bridge(env, "inputMode", "(Landroid/view/View;IIZIZI)V", pudu_nodes[node], (jint)kb, (jint)ret,
              (jboolean)(secure != 0), (jint)autocap, (jboolean)(correct != 0), (jint)limit);
}

static void pudu_do_announce(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "announce", "(Ljava/lang/String;)V", pudu_text(env, reader));
}

static void pudu_do_a11y_query(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "a11yQuery", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_hit_slop(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t top = pudu_word(reader), right = pudu_word(reader), bottom = pudu_word(reader), left = pudu_word(reader);
  pudu_bridge(env, "hitSlop", "(Landroid/view/View;IIII)V", pudu_nodes[node], (jint)top, (jint)right, (jint)bottom, (jint)left);
}

static void pudu_do_prefetch_image(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "prefetchImage", "(Ljava/lang/String;)V", pudu_text(env, reader));
}

static void pudu_do_image_tint(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t rgba = pudu_word(reader);
  pudu_bridge(env, "imageTint", "(Landroid/view/View;I)V", pudu_nodes[node], (jint)rgba);
}

static void pudu_do_vibrate(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "vibrate", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_print_html(JNIEnv *env, pudu_reader *reader) {
  jstring jobName = pudu_text(env, reader);
  jstring html = pudu_text(env, reader);
  pudu_bridge(env, "printHtml", "(Ljava/lang/String;Ljava/lang/String;)V", jobName, html);
}

static void pudu_do_sensor_watch(JNIEnv *env, pudu_reader *reader) {
  uint32_t kind = pudu_word(reader), intervalMs = pudu_word(reader);
  if (kind < 1 || kind > 4) pudu_stream_defect("watched unknown sensor kind", kind);
  pudu_bridge(env, "sensorWatch", "(II)V", (jint)kind, (jint)intervalMs);
}

static void pudu_do_scan_code(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), mask = pudu_word(reader);
  pudu_bridge(env, "scanCode", "(II)V", (jint)tag, (jint)mask);
}

static void pudu_do_register_push(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "registerPush", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_gradient(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t sx = pudu_word(reader), sy = pudu_word(reader), ex = pudu_word(reader), ey = pudu_word(reader);
  uint32_t startRgba = pudu_word(reader), endRgba = pudu_word(reader);
  pudu_bridge(env, "gradient", "(Landroid/view/View;IIIIII)V", pudu_nodes[node],
              (jint)sx, (jint)sy, (jint)ex, (jint)ey, (jint)startRgba, (jint)endRgba);
}

static void pudu_do_scroll_config(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), flags = pudu_word(reader);
  pudu_bridge(env, "scrollConfig", "(Landroid/view/View;I)V", pudu_nodes[node], (jint)flags);
}

static void pudu_do_map_region(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  int32_t lat = (int32_t)pudu_word(reader), lon = (int32_t)pudu_word(reader);
  int32_t dlat = (int32_t)pudu_word(reader), dlon = (int32_t)pudu_word(reader);
  uint32_t flags = pudu_word(reader);
  pudu_bridge(env, "mapRegion", "(Landroid/view/View;IIIII)V", pudu_nodes[node],
              (jint)lat, (jint)lon, (jint)dlat, (jint)dlon, (jint)flags);
}

static void pudu_do_media_seek(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), millis = pudu_word(reader);
  pudu_bridge(env, "mediaSeek", "(Landroid/view/View;I)V", pudu_nodes[node], (jint)millis);
}

static void pudu_do_media_volume(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader), permille = pudu_word(reader);
  pudu_bridge(env, "mediaVolume", "(Landroid/view/View;I)V", pudu_nodes[node], (jint)permille);
}

static void pudu_do_app_info(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "appInfo", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_screen_capture(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "screenCapture", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_cellular(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "cellular", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_system_ui(JNIEnv *env, pudu_reader *reader) {
  uint32_t rootBg = pudu_word(reader), navBar = pudu_word(reader), style = pudu_word(reader);
  pudu_bridge(env, "systemUi", "(III)V", (jint)rootBg, (jint)navBar, (jint)style);
}

static void pudu_do_splash_hide(JNIEnv *env, pudu_reader *reader) {
  uint32_t hide = pudu_word(reader), fadeMs = pudu_word(reader);
  pudu_bridge(env, "splashHide", "(ZI)V", (jboolean)(hide != 0), (jint)fadeMs);
}

static void pudu_do_apple_auth(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), scopes = pudu_word(reader);
  jstring nonce = pudu_text(env, reader);
  pudu_bridge(env, "appleAuth", "(IILjava/lang/String;)V", (jint)tag, (jint)scopes, nonce);
}

static void pudu_do_save_to_library(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), kind = pudu_word(reader);
  jstring path = pudu_text(env, reader);
  pudu_bridge(env, "saveToLibrary", "(IILjava/lang/String;)V", (jint)tag, (jint)kind, path);
}

static void pudu_do_image_edit(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), w = pudu_word(reader), h = pudu_word(reader);
  uint32_t rot = pudu_word(reader), flags = pudu_word(reader), quality = pudu_word(reader);
  jstring path = pudu_text(env, reader);
  pudu_bridge(env, "imageEdit", "(IIIIIILjava/lang/String;)V",
              (jint)tag, (jint)w, (jint)h, (jint)rot, (jint)flags, (jint)quality, path);
}

static void pudu_do_video_thumb(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), timeMs = pudu_word(reader), quality = pudu_word(reader);
  jstring src = pudu_text(env, reader);
  pudu_bridge(env, "videoThumb", "(IIILjava/lang/String;)V", (jint)tag, (jint)timeMs, (jint)quality, src);
}

static void pudu_do_watch_heading(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "watchHeading", "(Z)V", (jboolean)(pudu_word(reader) != 0));
}

static void pudu_do_geocode(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring addr = pudu_text(env, reader);
  pudu_bridge(env, "geocode", "(ILjava/lang/String;)V", (jint)tag, addr);
}

static void pudu_do_reverse_geocode(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  int32_t lat = (int32_t)pudu_word(reader), lon = (int32_t)pudu_word(reader);
  pudu_bridge(env, "reverseGeocode", "(III)V", (jint)tag, (jint)lat, (jint)lon);
}

static void pudu_do_bg_task(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), interval = pudu_word(reader), flags = pudu_word(reader);
  jstring taskId = pudu_text(env, reader);
  pudu_bridge(env, "bgTask", "(IIILjava/lang/String;)V", (jint)tag, (jint)interval, (jint)flags, taskId);
}

static void pudu_do_launch_intent(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), target = pudu_word(reader);
  jstring action = pudu_text(env, reader), uri = pudu_text(env, reader);
  pudu_bridge(env, "launchIntent", "(IILjava/lang/String;Ljava/lang/String;)V", (jint)tag, (jint)target, action, uri);
}

static void pudu_do_clip_query(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), readImg = pudu_word(reader);
  pudu_bridge(env, "clipQuery", "(IZ)V", (jint)tag, (jboolean)(readImg != 0));
}

static void pudu_do_clip_set_image(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "clipSetImage", "(Ljava/lang/String;)V", pudu_text(env, reader));
}

static void pudu_do_torch(JNIEnv *env, pudu_reader *reader) {
  uint32_t on = pudu_word(reader), level = pudu_word(reader);
  pudu_bridge(env, "torch", "(ZI)V", (jboolean)(on != 0), (jint)level);
}

static void pudu_do_quick_actions(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "quickActions", "(Ljava/lang/String;)V", pudu_text(env, reader));
}

static void pudu_do_speech_listen(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), active = pudu_word(reader);
  jstring loc = pudu_text(env, reader);
  pudu_bridge(env, "speechListen", "(IZLjava/lang/String;)V", (jint)tag, (jboolean)(active != 0), loc);
}

static void pudu_do_geofence(JNIEnv *env, pudu_reader *reader) {
  int32_t lat = (int32_t)pudu_word(reader), lon = (int32_t)pudu_word(reader);
  uint32_t radius = pudu_word(reader), flags = pudu_word(reader);
  jstring regionId = pudu_text(env, reader);
  pudu_bridge(env, "geofence", "(IIIILjava/lang/String;)V", (jint)lat, (jint)lon, (jint)radius, (jint)flags, regionId);
}

static void pudu_do_ble_scan(JNIEnv *env, pudu_reader *reader) {
  uint32_t active = pudu_word(reader);
  jstring uuid = pudu_text(env, reader);
  pudu_bridge(env, "bleScan", "(ZLjava/lang/String;)V", (jboolean)(active != 0), uuid);
}

static void pudu_do_nfc_scan(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring prompt = pudu_text(env, reader);
  pudu_bridge(env, "nfcScan", "(ILjava/lang/String;)V", (jint)tag, prompt);
}

static void pudu_do_iap_query(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring ids = pudu_text(env, reader);
  pudu_bridge(env, "iapQuery", "(ILjava/lang/String;)V", (jint)tag, ids);
}

static void pudu_do_iap_purchase(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring pid = pudu_text(env, reader);
  pudu_bridge(env, "iapPurchase", "(ILjava/lang/String;)V", (jint)tag, pid);
}

static void pudu_do_iap_restore(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "iapRestore", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_audio_session(JNIEnv *env, pudu_reader *reader) {
  uint32_t cat = pudu_word(reader), flags = pudu_word(reader);
  pudu_bridge(env, "audioSession", "(II)V", (jint)cat, (jint)flags);
}

static void pudu_do_audio_record(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), active = pudu_word(reader), hz = pudu_word(reader);
  pudu_bridge(env, "audioRecord", "(IZI)V", (jint)tag, (jboolean)(active != 0), (jint)hz);
}

static void pudu_do_diag_query(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "diagQuery", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_live_progress(JNIEnv *env, pudu_reader *reader) {
  uint32_t id = pudu_word(reader), prog = pudu_word(reader), maxProg = pudu_word(reader);
  jstring title = pudu_text(env, reader), body = pudu_text(env, reader);
  pudu_bridge(env, "liveProgress", "(IIILjava/lang/String;Ljava/lang/String;)V",
              (jint)id, (jint)prog, (jint)maxProg, title, body);
}

static void pudu_do_keep_awake(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "keepAwake", "(Z)V", (jboolean)(pudu_word(reader) != 0));
}

static void pudu_do_contacts_query(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), limit = pudu_word(reader);
  jstring q = pudu_text(env, reader);
  pudu_bridge(env, "contactsQuery", "(IILjava/lang/String;)V", (jint)tag, (jint)limit, q);
}

static void pudu_do_contacts_add(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring given = pudu_text(env, reader), family = pudu_text(env, reader);
  jstring phone = pudu_text(env, reader), email = pudu_text(env, reader);
  pudu_bridge(env, "contactsAdd", "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V",
              (jint)tag, given, family, phone, email);
}

static void pudu_do_contacts_delete(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring cid = pudu_text(env, reader);
  pudu_bridge(env, "contactsDelete", "(ILjava/lang/String;)V", (jint)tag, cid);
}

static void pudu_do_calendar_query(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), s = pudu_word(reader), e = pudu_word(reader);
  pudu_bridge(env, "calendarQuery", "(III)V", (jint)tag, (jint)s, (jint)e);
}

static void pudu_do_calendar_delete(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring eid = pudu_text(env, reader);
  pudu_bridge(env, "calendarDelete", "(ILjava/lang/String;)V", (jint)tag, eid);
}

static void pudu_do_haptic_play(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "hapticPlay", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_locale_query(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "localeQuery", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_font_load(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring family = pudu_text(env, reader), path = pudu_text(env, reader);
  pudu_bridge(env, "fontLoad", "(ILjava/lang/String;Ljava/lang/String;)V", (jint)tag, family, path);
}

static void pudu_do_net_details(JNIEnv *env, pudu_reader *reader) {
  pudu_bridge(env, "netDetails", "(I)V", (jint)pudu_word(reader));
}

static void pudu_do_download_file(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring url = pudu_text(env, reader), dest = pudu_text(env, reader);
  pudu_bridge(env, "downloadFile", "(ILjava/lang/String;Ljava/lang/String;)V", (jint)tag, url, dest);
}

static void pudu_do_upload_file(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring url = pudu_text(env, reader), src = pudu_text(env, reader), method = pudu_text(env, reader);
  pudu_bridge(env, "uploadFile", "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/String;)V", (jint)tag, url, src, method);
}

static void pudu_do_reminders_query(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), inc = pudu_word(reader);
  pudu_bridge(env, "remindersQuery", "(IZ)V", (jint)tag, (jboolean)(inc != 0));
}

static void pudu_do_reminders_add(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), due = pudu_word(reader);
  jstring title = pudu_text(env, reader), notes = pudu_text(env, reader);
  pudu_bridge(env, "remindersAdd", "(IILjava/lang/String;Ljava/lang/String;)V", (jint)tag, (jint)due, title, notes);
}

static void pudu_do_reminders_complete(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), done = pudu_word(reader);
  jstring rid = pudu_text(env, reader);
  pudu_bridge(env, "remindersComplete", "(IZLjava/lang/String;)V", (jint)tag, (jboolean)(done != 0), rid);
}

static void pudu_do_plugin_call(JNIEnv *env, pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  jstring plugin = pudu_text(env, reader), method = pudu_text(env, reader), payload = pudu_text(env, reader);
  pudu_bridge(env, "pluginCall", "(ILjava/lang/String;Ljava/lang/String;Ljava/lang/String;)V",
              (jint)tag, plugin, method, payload);
}

static void pudu_do_custom_prop(JNIEnv *env, pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  jstring typeName = pudu_text(env, reader), key = pudu_text(env, reader), value = pudu_text(env, reader);
  pudu_bridge(env, "customProp", "(Landroid/view/View;Ljava/lang/String;Ljava/lang/String;Ljava/lang/String;)V",
              pudu_nodes[node], typeName, key, value);
}

static void (*const pudu_instruction_table[PUDU_UI_INSTRUCTIONS])(JNIEnv *, pudu_reader *) = {
  [PUDU_UI_CREATE] = pudu_do_create, [PUDU_UI_TEXT] = pudu_do_text, [PUDU_UI_APPEND] = pudu_do_append,
  [PUDU_UI_ROOT] = pudu_do_root, [PUDU_UI_TAG] = pudu_do_tag, [PUDU_UI_RESET] = pudu_do_reset,
  [PUDU_UI_STATE] = pudu_do_state, [PUDU_UI_HINT] = pudu_do_hint, [PUDU_UI_NAME] = pudu_do_name,
  [PUDU_UI_INSERT] = pudu_do_insert, [PUDU_UI_REMOVE] = pudu_do_remove, [PUDU_UI_MOVE] = pudu_do_insert,
  [PUDU_UI_THEME] = pudu_do_theme, [PUDU_UI_APPEARANCE] = pudu_do_appearance, [PUDU_UI_STYLE] = pudu_do_style,
  [PUDU_UI_COLOR] = pudu_do_color, [PUDU_UI_RANGE] = pudu_do_range, [PUDU_UI_COLUMNS] = pudu_do_columns,
  [PUDU_UI_MATERIAL_SET] = pudu_do_material, [PUDU_UI_GESTURES] = pudu_do_gestures, [PUDU_UI_ALERT] = pudu_do_alert,
  [PUDU_UI_VALUE] = pudu_do_value, [PUDU_UI_HAPTIC] = pudu_do_haptic, [PUDU_UI_TRAITS] = pudu_do_traits,
  [PUDU_UI_ACCESS_HINT] = pudu_do_access_hint, [PUDU_UI_ACCESS_VALUE] = pudu_do_access_value,
  [PUDU_UI_MENU] = pudu_do_menu, [PUDU_UI_ANIMATE] = pudu_do_animate, [PUDU_UI_NAVIGATE] = pudu_do_navigate,
  [PUDU_UI_REFRESH] = pudu_do_refresh, [PUDU_UI_FETCH] = pudu_do_fetch, [PUDU_UI_CANCEL] = pudu_do_cancel,
  [PUDU_UI_WAKE] = pudu_do_wake, [PUDU_UI_BOUNDS] = pudu_do_bounds, [PUDU_UI_SOURCE] = pudu_do_source,
  [PUDU_UI_OPEN] = pudu_do_open, [PUDU_UI_FOLLOW] = pudu_do_follow, [PUDU_UI_KEEP] = pudu_do_keep, [PUDU_UI_IMMERSIVE] = pudu_do_immersive, [PUDU_UI_SHARE] = pudu_do_share, [PUDU_UI_COPY] = pudu_do_copy, [PUDU_UI_PASTE] = pudu_do_paste,
  [PUDU_UI_STATUS] = pudu_do_status, [PUDU_UI_FRAME] = pudu_do_frame, [PUDU_UI_TRANSFORM] = pudu_do_transform, [PUDU_UI_OPACITY] = pudu_do_opacity, [PUDU_UI_BOX] = pudu_do_box, [PUDU_UI_LAYOUT] = pudu_do_layout, [PUDU_UI_DRAW] = pudu_do_draw, [PUDU_UI_FOCUS] = pudu_do_focus, [PUDU_UI_SCROLL_TO] = pudu_do_scroll_to, [PUDU_UI_TOAST] = pudu_do_toast,
  [PUDU_UI_DIRS] = pudu_do_dirs, [PUDU_UI_LOCALE] = pudu_do_locale,
  [PUDU_UI_FONT] = pudu_do_font, [PUDU_UI_PREF] = pudu_do_pref, [PUDU_UI_INPUT_MODE] = pudu_do_input_mode,
  [PUDU_UI_ANNOUNCE] = pudu_do_announce, [PUDU_UI_A11Y_QUERY] = pudu_do_a11y_query,
  [PUDU_UI_NET_QUERY] = pudu_do_net_query, [PUDU_UI_WS_OPEN] = pudu_do_ws_open, [PUDU_UI_WS_SEND] = pudu_do_ws_send,
  [PUDU_UI_WS_CLOSE] = pudu_do_ws_close, [PUDU_UI_BIOMETRIC] = pudu_do_biometric, [PUDU_UI_NOTIFY] = pudu_do_notify,
  [PUDU_UI_SCREEN_CFG] = pudu_do_screen_cfg, [PUDU_UI_BLUR] = pudu_do_blur, [PUDU_UI_PERM_QUERY] = pudu_do_perm_query,
  [PUDU_UI_HIT_SLOP] = pudu_do_hit_slop,
  [PUDU_UI_PREFETCH_IMAGE] = pudu_do_prefetch_image,
  [PUDU_UI_IMAGE_TINT] = pudu_do_image_tint,
  [PUDU_UI_VIBRATE] = pudu_do_vibrate,
  [PUDU_UI_PRINT_HTML] = pudu_do_print_html,
  [PUDU_UI_SENSOR_WATCH] = pudu_do_sensor_watch,
  [PUDU_UI_SCAN_CODE] = pudu_do_scan_code,
  [PUDU_UI_REGISTER_PUSH] = pudu_do_register_push,
  [PUDU_UI_GRADIENT] = pudu_do_gradient,
  [PUDU_UI_SCROLL_CONFIG] = pudu_do_scroll_config,
  [PUDU_UI_MAP_REGION] = pudu_do_map_region,
  [PUDU_UI_MEDIA_SEEK] = pudu_do_media_seek,
  [PUDU_UI_MEDIA_VOLUME] = pudu_do_media_volume,
  [PUDU_UI_APP_INFO] = pudu_do_app_info,
  [PUDU_UI_SCREEN_CAPTURE] = pudu_do_screen_capture,
  [PUDU_UI_CELLULAR] = pudu_do_cellular,
  [PUDU_UI_SYSTEM_UI] = pudu_do_system_ui,
  [PUDU_UI_SPLASH_HIDE] = pudu_do_splash_hide,
  [PUDU_UI_APPLE_AUTH] = pudu_do_apple_auth,
  [PUDU_UI_SAVE_TO_LIBRARY] = pudu_do_save_to_library,
  [PUDU_UI_IMAGE_EDIT] = pudu_do_image_edit,
  [PUDU_UI_VIDEO_THUMB] = pudu_do_video_thumb,
  [PUDU_UI_WATCH_HEADING] = pudu_do_watch_heading,
  [PUDU_UI_GEOCODE] = pudu_do_geocode,
  [PUDU_UI_REVERSE_GEOCODE] = pudu_do_reverse_geocode,
  [PUDU_UI_BG_TASK] = pudu_do_bg_task,
  [PUDU_UI_LAUNCH_INTENT] = pudu_do_launch_intent,
  [PUDU_UI_CLIP_QUERY] = pudu_do_clip_query,
  [PUDU_UI_CLIP_SET_IMAGE] = pudu_do_clip_set_image,
  [PUDU_UI_TORCH] = pudu_do_torch,
  [PUDU_UI_QUICK_ACTIONS] = pudu_do_quick_actions,
  [PUDU_UI_SPEECH_LISTEN] = pudu_do_speech_listen,
  [PUDU_UI_GEOFENCE] = pudu_do_geofence,
  [PUDU_UI_BLE_SCAN] = pudu_do_ble_scan,
  [PUDU_UI_NFC_SCAN] = pudu_do_nfc_scan,
  [PUDU_UI_IAP_QUERY] = pudu_do_iap_query,
  [PUDU_UI_IAP_PURCHASE] = pudu_do_iap_purchase,
  [PUDU_UI_IAP_RESTORE] = pudu_do_iap_restore,
  [PUDU_UI_AUDIO_SESSION] = pudu_do_audio_session,
  [PUDU_UI_AUDIO_RECORD] = pudu_do_audio_record,
  [PUDU_UI_DIAG_QUERY] = pudu_do_diag_query,
  [PUDU_UI_LIVE_PROGRESS] = pudu_do_live_progress,
  [PUDU_UI_KEEP_AWAKE] = pudu_do_keep_awake,
  [PUDU_UI_CONTACTS_QUERY] = pudu_do_contacts_query,
  [PUDU_UI_CONTACTS_ADD] = pudu_do_contacts_add,
  [PUDU_UI_CONTACTS_DELETE] = pudu_do_contacts_delete,
  [PUDU_UI_CALENDAR_QUERY] = pudu_do_calendar_query,
  [PUDU_UI_CALENDAR_DELETE] = pudu_do_calendar_delete,
  [PUDU_UI_HAPTIC_PLAY] = pudu_do_haptic_play,
  [PUDU_UI_LOCALE_QUERY] = pudu_do_locale_query,
  [PUDU_UI_FONT_LOAD] = pudu_do_font_load,
  [PUDU_UI_NET_DETAILS] = pudu_do_net_details,
  [PUDU_UI_DOWNLOAD_FILE] = pudu_do_download_file,
  [PUDU_UI_UPLOAD_FILE] = pudu_do_upload_file,
  [PUDU_UI_REMINDERS_QUERY] = pudu_do_reminders_query,
  [PUDU_UI_REMINDERS_ADD] = pudu_do_reminders_add,
  [PUDU_UI_REMINDERS_COMPLETE] = pudu_do_reminders_complete,
  [PUDU_UI_PLUGIN_CALL] = pudu_do_plugin_call,
  [PUDU_UI_CUSTOM_PROP] = pudu_do_custom_prop,
  [PUDU_UI_TEXT_FLOW] = pudu_do_text_flow, [PUDU_UI_SCROLL_COVER] = pudu_do_scroll_cover,
  [PUDU_UI_PERMISSIONS] = pudu_do_permissions, [PUDU_UI_PERMISSION] = pudu_do_permission,
  [PUDU_UI_SETTINGS] = pudu_do_settings, [PUDU_UI_TABS] = pudu_do_tabs,
  [PUDU_UI_STORE_READ] = pudu_do_store_read, [PUDU_UI_STORE_WRITE] = pudu_do_store_write, [PUDU_UI_STORE_REMOVE] = pudu_do_store_remove,
  [PUDU_UI_DEVICE] = pudu_do_device, [PUDU_UI_NETWORK] = pudu_do_network, [PUDU_UI_AWAKE] = pudu_do_awake,
  [PUDU_UI_LOCATE] = pudu_do_locate, [PUDU_UI_TRACK] = pudu_do_track,
  [PUDU_UI_SCHEDULE_NOTE] = pudu_do_schedule_note, [PUDU_UI_UNNOTIFY] = pudu_do_unnotify, [PUDU_UI_AUTHENTICATE] = pudu_do_authenticate,
  [PUDU_UI_BROWSE] = pudu_do_browse, [PUDU_UI_SPEAK] = pudu_do_speak, [PUDU_UI_HUSH] = pudu_do_hush,
  [PUDU_UI_BATTERY] = pudu_do_battery, [PUDU_UI_BRIGHTNESS] = pudu_do_brightness, [PUDU_UI_ORIENTATION] = pudu_do_orientation,
  [PUDU_UI_SENSE] = pudu_do_sense, [PUDU_UI_PICK_IMAGE] = pudu_do_pick_image,
  [PUDU_UI_LOAD] = pudu_do_load, [PUDU_UI_MEDIA] = pudu_do_media, [PUDU_UI_AUDIO] = pudu_do_audio,
  [PUDU_UI_DISMISS_KEYBOARD] = pudu_do_dismiss_keyboard, [PUDU_UI_BACK] = pudu_do_back,
  [PUDU_UI_PICK_CONTACT] = pudu_do_pick_contact, [PUDU_UI_PICK_DOCUMENT] = pudu_do_pick_document,
  [PUDU_UI_TAKE_PHOTO] = pudu_do_take_photo, [PUDU_UI_RECORD] = pudu_do_record, [PUDU_UI_BADGE] = pudu_do_badge,
  [PUDU_UI_SECURE] = pudu_do_secure, [PUDU_UI_BRIEF_TOAST] = pudu_do_brief_toast,
  [PUDU_UI_SHARE_FILE] = pudu_do_share_file, [PUDU_UI_REVIEW] = pudu_do_review, [PUDU_UI_ADD_EVENT] = pudu_do_add_event,
  [PUDU_UI_COMPOSE_MAIL] = pudu_do_compose_mail, [PUDU_UI_COMPOSE_MESSAGE] = pudu_do_compose_message,
  [PUDU_UI_OPTIONS] = pudu_do_options, [PUDU_UI_COUNT] = pudu_do_count, [PUDU_UI_MOMENT] = pudu_do_moment,
  [PUDU_UI_KEYCHAIN] = pudu_do_keychain, [PUDU_UI_POWER_QUERY] = pudu_do_power_query, [PUDU_UI_MEDIA_PICK] = pudu_do_media_pick, [PUDU_UI_ACTIONS] = pudu_do_actions,
};

/* A commit waiting for the main thread, backed by a reusable grow-only buffer
   (zero malloc/free per frame). */
typedef struct {
  uint8_t *bytes;
  uint64_t length;
  int shown;
} pudu_commit;

static pthread_mutex_t pudu_commit_lock = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t pudu_commit_shown = PTHREAD_COND_INITIALIZER;
static uint8_t *pudu_commit_buf;
static uint64_t pudu_commit_cap;
static int pudu_android_first_frame_logged;

static double pudu_monotonic_ms(void) {
  struct timespec ts;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (double)ts.tv_sec * 1000.0 + (double)ts.tv_nsec / 1000000.0;
}

/* Applies one commit from the program thread: copied into the persistent
   buffer, posted to the main thread, and awaited until shown. */
void pudu_ui_apply(const void *stream, uint64_t length) {
  uint64_t need = length == 0 ? 1 : length;
  if (need > pudu_commit_cap) {
    uint64_t next = pudu_commit_cap < 4096 ? 4096 : pudu_commit_cap;
    while (next < need) next *= 2;
    uint8_t *grown = (uint8_t *)realloc(pudu_commit_buf, (size_t)next);
    if (grown == NULL) abort();
    pudu_commit_buf = grown;
    pudu_commit_cap = next;
  }
  memcpy(pudu_commit_buf, stream, (size_t)length);
  pudu_commit commit = { pudu_commit_buf, length, 0 };
  JNIEnv *env = pudu_env();
  pudu_bridge(env, "post", "(J)V", (jlong)(intptr_t)&commit);
  pthread_mutex_lock(&pudu_commit_lock);
  while (!commit.shown) pthread_cond_wait(&pudu_commit_shown, &pudu_commit_lock);
  pthread_mutex_unlock(&pudu_commit_lock);
}

/* PuduBridge.applyCommit, on the main thread: instructions batched 16 per
   JNI local reference frame, then stale list windows and first-frame telemetry. */
JNIEXPORT void JNICALL Java_org_pudu_PuduBridge_applyCommit(JNIEnv *env, jclass type, jlong handle) {
  double apply_start_ms = pudu_monotonic_ms();
  pudu_commit *commit = (pudu_commit *)(intptr_t)handle;
  pudu_reader reader = { commit->bytes, commit->length, 0 };
  uint32_t batch = 0;
  (void)type;
  if ((*env)->PushLocalFrame(env, 128) != 0) pudu_host_defect("no room for local references");
  while (reader.at < reader.length) {
    uint32_t code = pudu_word(&reader);
    if (code >= PUDU_UI_INSTRUCTIONS || pudu_instruction_table[code] == NULL) pudu_stream_defect("used unknown instruction", code);
    pudu_instruction_table[code](env, &reader);
    if (++batch == 16) {
      (*env)->PopLocalFrame(env, NULL);
      if ((*env)->PushLocalFrame(env, 128) != 0) pudu_host_defect("no room for local references");
      batch = 0;
    }
  }
  (*env)->PopLocalFrame(env, NULL);
  for (uint32_t node = 0; node < pudu_node_room; node++) {
    if (pudu_stores[node] != NULL) pudu_rows_reload(env, pudu_nodes[node], pudu_stores[node]);
  }
  if (pudu_motion_pending) pudu_motion_runs += 1;
  pudu_motion_pending = 0;
  if (!pudu_android_first_frame_logged) {
    uint32_t live = 0;
    for (uint32_t node = 0; node < pudu_node_room; node++) {
      if (pudu_nodes[node] != NULL) live++;
    }
    pudu_android_first_frame_logged = 1;
    printf("PUDU_PERF apply_ms=%.3f nodes=%u\n", pudu_monotonic_ms() - apply_start_ms, live);
    fflush(stdout);
  }
  pthread_mutex_lock(&pudu_commit_lock);
  commit->shown = 1;
  pthread_cond_broadcast(&pudu_commit_shown);
  pthread_mutex_unlock(&pudu_commit_lock);
}

/* PuduBridge.rowView: the row a list's cell shows at a position, or null. */
JNIEXPORT jobject JNICALL Java_org_pudu_PuduBridge_rowView(JNIEnv *env, jclass type, jint list, jint position) {
  int found = 0;
  uint32_t node;
  (void)type;
  if ((uint32_t)list >= pudu_node_room || pudu_stores[list] == NULL) return NULL;
  node = pudu_rows_at(pudu_stores[list], position, &found);
  return found ? (*env)->NewLocalRef(env, pudu_nodes[node]) : NULL;
}

/* PuduBridge.configured: the system's night mode changed or was first read. */
JNIEXPORT void JNICALL Java_org_pudu_PuduBridge_configured(JNIEnv *env, jclass type, jboolean night) {
  (void)type;
  pudu_system_night = night != JNI_FALSE;
  if (pudu_nodes != NULL) pudu_repaint(env);
}

/* Prints what each shown node reports, in the order the screen shows them. */
static void pudu_report(JNIEnv *env, jobject view) {
  uint32_t node = 0;
  int known = 0;
  if (view == NULL) return;
  for (uint32_t i = 0; i < pudu_node_room && !known; i++) {
    if (pudu_nodes[i] != NULL && (*env)->IsSameObject(env, pudu_nodes[i], view)) { node = i; known = 1; }
  }
  if (!known) return;
  const pudu_kind *kind = pudu_node_kind(node);
  if (kind->shown != NULL) {
    jstring shown = kind->shown(env, view);
    char *text = pudu_utf8(env, shown);
    printf("PUDU_LABEL %s\n", text);
    free(text);
  }
  if (kind->listed) {
    for (uint32_t i = 0; i < pudu_stores[node]->count; i++) pudu_report(env, pudu_nodes[pudu_stores[node]->rows[i]]);
  } else if (kind->children != NULL) {
    jobject group = kind->children(env, view);
    jint count = pudu_call_int(env, group, "getChildCount", "()I");
    for (jint i = 0; i < count; i++) {
      jobject child = pudu_call_object(env, group, "getChildAt", "(I)Landroid/view/View;", i);
      pudu_report(env, child);
      (*env)->DeleteLocalRef(env, child);
    }
    (*env)->DeleteLocalRef(env, group);
  }
}

/* PuduBridge.selfTest, on the main thread once the first frame is shown:
   types into every field and switches every toggle on when asked, drives
   every value control when asked, taps every button `taps` times, then asks
   the program to stop, exactly as a person's input would arrive. */
JNIEXPORT void JNICALL Java_org_pudu_PuduBridge_selfTest(JNIEnv *env, jclass type, jint taps, jstring typed, jboolean controls) {
  (void)type;
  for (uint32_t node = 0; node < pudu_node_room; node++) {
    const pudu_kind *kind = &pudu_kind_table[pudu_kinds[node]];
    if (pudu_nodes[node] == NULL) continue;
    if (typed != NULL && kind->fill != NULL) kind->fill(env, pudu_nodes[node], typed);
    if (controls && kind->drive != NULL) kind->drive(env, pudu_nodes[node]);
  }
  for (jint i = 0; i < taps; i++) {
    for (uint32_t node = 0; node < pudu_node_room; node++) {
      const pudu_kind *kind = &pudu_kind_table[pudu_kinds[node]];
      if (pudu_nodes[node] != NULL && kind->press != NULL) kind->press(env, pudu_nodes[node]);
    }
  }
  pudu_queue(PUDU_UI_STOPPED, 0, NULL, 0);
}

/* PuduBridge.report, on the main thread after the program ended. */
JNIEXPORT void JNICALL Java_org_pudu_PuduBridge_report(JNIEnv *env, jclass type) {
  (void)type;
  if (pudu_shown_root != NULL) {
    pudu_report(env, pudu_shown_root);
  } else {
    jobject top = pudu_bridge_object(env, "navigationTop", "()Landroid/view/View;");
    pudu_report(env, top);
    if (top != NULL) (*env)->DeleteLocalRef(env, top);
  }
  if (pudu_motion_runs > 0) puts("PUDU_MOTION animated");
  fflush(stdout);
}

/* Standard output and error go to the system log, line by line. */
static int pudu_log_pipe[2];

static void *pudu_log_lines(void *unused) {
  char line[1024];
  FILE *source = fdopen(pudu_log_pipe[0], "r");
  (void)unused;
  while (source != NULL && fgets(line, sizeof line, source) != NULL) __android_log_write(ANDROID_LOG_INFO, "pudu", line);
  return NULL;
}

static void *pudu_program_thread(void *unused) {
  int status;
  JNIEnv *env = pudu_env();
  (void)unused;
  status = pudu_program_run(0, NULL);
  printf("PUDU_PROGRAM_STATUS %d\n", status);
  fflush(stdout);
  pudu_bridge(env, "finish", "(IZ)V", (jint)status, (jboolean)pudu_self_testing);
  (*pudu_vm)->DetachCurrentThread(pudu_vm);
  return NULL;
}

JNIEXPORT jint JNI_OnLoad(JavaVM *vm, void *reserved) {
  (void)reserved;
  pudu_vm = vm;
  return JNI_VERSION_1_6;
}

/* PuduBridge.start, on the main thread from the activity: holds the bridge
   classes and the activity, sends output to the log, and starts the program. */
JNIEXPORT void JNICALL Java_org_pudu_PuduBridge_start(JNIEnv *env, jclass type, jobject activity, jobject root,
                                                      jfloat density, jboolean night, jboolean testing) {
  pthread_t log, program;
  pudu_bridge_class = (*env)->NewGlobalRef(env, type);
  pudu_listener_class = pudu_class(env, "org/pudu/PuduListener");
  pudu_activity = (*env)->NewGlobalRef(env, activity);
  pudu_root_group = (*env)->NewGlobalRef(env, root);
  pudu_density = density;
  pudu_system_night = night != JNI_FALSE;
  pudu_self_testing = testing != JNI_FALSE;
  pudu_theme_reset();
  /* A program that sets no theme still draws on the ground its ink assumes. */
  pudu_repaint(env);
  setvbuf(stdout, NULL, _IOLBF, 0);
  setvbuf(stderr, NULL, _IONBF, 0);
  if (pipe(pudu_log_pipe) == 0) {
    dup2(pudu_log_pipe[1], 1);
    dup2(pudu_log_pipe[1], 2);
    pthread_create(&log, NULL, pudu_log_lines, NULL);
    pthread_detach(log);
  }
  pthread_create(&program, NULL, pudu_program_thread, NULL);
  pthread_detach(program);
}
