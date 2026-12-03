#ifndef PUDU_IOS_PLUGIN_H
#define PUDU_IOS_PLUGIN_H

/* Agnostic native iOS plugin runtime (API v1):
   - Async command/event bus (opcode 209 / event 110)
   - Lifecycle, URL, push-token, and presenter hooks
   - Custom native UIView registry (kind 25 / opcode 210) */
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "pudu_ios_events.h"
#include "pudu_ios_nodes.h"
#include "pudu_ios_stream.h"

#define PUDU_PLUGIN_API_VERSION 1

typedef void (*pudu_plugin_handler)(uint32_t tag, const char *method, const char *payload);
typedef int (*pudu_plugin_url_hook)(const char *url);
typedef void (*pudu_plugin_lifecycle_hook)(int state);
typedef void (*pudu_plugin_push_token_hook)(const uint8_t *bytes, uint32_t length);
typedef void *(*pudu_view_make_fn)(const char *initial_props);
typedef void (*pudu_view_update_fn)(void *view, const char *key, const char *value);
typedef void (*pudu_view_destroy_fn)(void *view);

typedef struct {
  char name[64];
  pudu_plugin_handler handler;
} pudu_plugin_entry;

typedef struct {
  char type_name[64];
  pudu_view_make_fn make;
  pudu_view_update_fn update;
  pudu_view_destroy_fn destroy;
} pudu_view_entry;

enum {
  PUDU_MAX_PLUGINS = 64,
  PUDU_MAX_HOOKS = 32,
  PUDU_MAX_CUSTOM_VIEWS = 64
};

static pudu_plugin_entry pudu_plugins[PUDU_MAX_PLUGINS];
static uint32_t pudu_plugin_count = 0;

static pudu_plugin_url_hook pudu_url_hooks[PUDU_MAX_HOOKS];
static uint32_t pudu_url_hook_count = 0;

static pudu_plugin_lifecycle_hook pudu_lifecycle_hooks[PUDU_MAX_HOOKS];
static uint32_t pudu_lifecycle_hook_count = 0;

static pudu_plugin_push_token_hook pudu_push_hooks[PUDU_MAX_HOOKS];
static uint32_t pudu_push_hook_count = 0;

static pudu_view_entry pudu_custom_views[PUDU_MAX_CUSTOM_VIEWS];
static uint32_t pudu_custom_view_count = 0;

static const void *pudu_custom_inner_key = &pudu_custom_inner_key;
static const void *pudu_custom_guard_key = &pudu_custom_guard_key;

@interface PuduCustomViewGuard : NSObject
@property (nonatomic, assign) void *targetView;
@property (nonatomic, assign) pudu_view_destroy_fn destroyFn;
@end

@implementation PuduCustomViewGuard
- (void)dealloc {
  if (self.destroyFn != NULL && self.targetView != NULL) {
    self.destroyFn(self.targetView);
  }
}
@end

void pudu_plugin_register(const char *name, pudu_plugin_handler handler) {
  if (name == NULL || handler == NULL) return;
  for (uint32_t i = 0; i < pudu_plugin_count; i++) {
    if (strcmp(pudu_plugins[i].name, name) == 0) {
      fprintf(stderr, "pudu: warning: plugin '%s' registered more than once; replacing handler\n", name);
      pudu_plugins[i].handler = handler;
      return;
    }
  }
  if (pudu_plugin_count >= PUDU_MAX_PLUGINS) return;
  strncpy(pudu_plugins[pudu_plugin_count].name, name, sizeof(pudu_plugins[0].name) - 1);
  pudu_plugins[pudu_plugin_count].name[sizeof(pudu_plugins[0].name) - 1] = '\0';
  pudu_plugins[pudu_plugin_count].handler = handler;
  pudu_plugin_count++;
}

void pudu_plugin_emit(uint32_t tag, int ok, const char *payload) {
  NSString *text = payload != NULL ? [NSString stringWithUTF8String:payload] : @"";
  if ([NSThread isMainThread]) {
    pudu_queue(PUDU_UI_PLUGIN_EVENT, tag, text, ok ? 1u : 0u);
  } else {
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_PLUGIN_EVENT, tag, text, ok ? 1u : 0u);
    });
  }
}

void *pudu_plugin_view_controller(void) {
  return (__bridge void *)pudu_alert_presenter;
}

void pudu_plugin_on_open_url(pudu_plugin_url_hook hook) {
  if (hook == NULL || pudu_url_hook_count >= PUDU_MAX_HOOKS) return;
  pudu_url_hooks[pudu_url_hook_count++] = hook;
}

void pudu_plugin_on_lifecycle(pudu_plugin_lifecycle_hook hook) {
  if (hook == NULL || pudu_lifecycle_hook_count >= PUDU_MAX_HOOKS) return;
  pudu_lifecycle_hooks[pudu_lifecycle_hook_count++] = hook;
}

void pudu_plugin_on_push_token(pudu_plugin_push_token_hook hook) {
  if (hook == NULL || pudu_push_hook_count >= PUDU_MAX_HOOKS) return;
  pudu_push_hooks[pudu_push_hook_count++] = hook;
}

void pudu_plugin_register_view(const char *type_name, pudu_view_make_fn make_fn,
                               pudu_view_update_fn update_fn, pudu_view_destroy_fn destroy_fn) {
  if (type_name == NULL || make_fn == NULL) return;
  for (uint32_t i = 0; i < pudu_custom_view_count; i++) {
    if (strcmp(pudu_custom_views[i].type_name, type_name) == 0) {
      pudu_custom_views[i].make = make_fn;
      pudu_custom_views[i].update = update_fn;
      pudu_custom_views[i].destroy = destroy_fn;
      return;
    }
  }
  if (pudu_custom_view_count >= PUDU_MAX_CUSTOM_VIEWS) return;
  strncpy(pudu_custom_views[pudu_custom_view_count].type_name, type_name, sizeof(pudu_custom_views[0].type_name) - 1);
  pudu_custom_views[pudu_custom_view_count].type_name[sizeof(pudu_custom_views[0].type_name) - 1] = '\0';
  pudu_custom_views[pudu_custom_view_count].make = make_fn;
  pudu_custom_views[pudu_custom_view_count].update = update_fn;
  pudu_custom_views[pudu_custom_view_count].destroy = destroy_fn;
  pudu_custom_view_count++;
}

static int pudu_plugin_dispatch_open_url(NSString *url) {
  if (url == nil) return 0;
  const char *utf8 = url.UTF8String;
  for (uint32_t i = 0; i < pudu_url_hook_count; i++) {
    if (pudu_url_hooks[i](utf8)) return 1;
  }
  return 0;
}

static void pudu_plugin_dispatch_lifecycle(int state) {
  for (uint32_t i = 0; i < pudu_lifecycle_hook_count; i++) {
    pudu_lifecycle_hooks[i](state);
  }
}

static void pudu_plugin_dispatch_push_token(NSData *token) {
  if (token == nil) return;
  for (uint32_t i = 0; i < pudu_push_hook_count; i++) {
    pudu_push_hooks[i]((const uint8_t *)token.bytes, (uint32_t)token.length);
  }
}

static const pudu_view_entry *pudu_find_custom_view(const char *type_name) {
  if (type_name == NULL) return NULL;
  for (uint32_t i = 0; i < pudu_custom_view_count; i++) {
    if (strcmp(pudu_custom_views[i].type_name, type_name) == 0) return &pudu_custom_views[i];
  }
  return NULL;
}

static void pudu_do_plugin_call(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *plugin = pudu_text(reader);
  NSString *method = pudu_text(reader);
  NSString *payload = pudu_text(reader);
  const char *pName = plugin.UTF8String ?: "";
  for (uint32_t i = 0; i < pudu_plugin_count; i++) {
    if (strcmp(pudu_plugins[i].name, pName) == 0) {
      pudu_plugins[i].handler(tag, method.UTF8String ?: "", payload.UTF8String ?: "");
      return;
    }
  }
  NSString *err = [NSString stringWithFormat:@"plugin not registered: %@", plugin ?: @""];
  pudu_queue(PUDU_UI_PLUGIN_EVENT, tag, err, 0u);
}

static void pudu_do_custom_prop(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  NSString *typeName = pudu_text(reader);
  NSString *key = pudu_text(reader);
  NSString *value = pudu_text(reader);
  UIView *container = pudu_node_view(node);
  const pudu_view_entry *entry = pudu_find_custom_view(typeName.UTF8String);
  if (entry == NULL) return;
  UIView *inner = objc_getAssociatedObject(container, pudu_custom_inner_key);
  if (inner == nil && [key isEqualToString:@"__type__"]) {
    void *raw = entry->make(value.UTF8String ?: "");
    if (raw == NULL) return;
    inner = (__bridge_transfer UIView *)raw;
    inner.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:inner];
    [NSLayoutConstraint activateConstraints:@[
      [inner.topAnchor constraintEqualToAnchor:container.topAnchor],
      [inner.bottomAnchor constraintEqualToAnchor:container.bottomAnchor],
      [inner.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
      [inner.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
    ]];
    objc_setAssociatedObject(container, pudu_custom_inner_key, inner, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (entry->destroy != NULL) {
      PuduCustomViewGuard *guard = [PuduCustomViewGuard new];
      guard.targetView = (__bridge void *)inner;
      guard.destroyFn = entry->destroy;
      objc_setAssociatedObject(container, pudu_custom_guard_key, guard, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return;
  }
  if (inner != nil && entry->update != NULL && ![key isEqualToString:@"__type__"]) {
    entry->update((__bridge void *)inner, key.UTF8String ?: "", value.UTF8String ?: "");
  }
}

#endif
