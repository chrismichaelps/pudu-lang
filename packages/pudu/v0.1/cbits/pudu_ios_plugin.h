#ifndef PUDU_IOS_PLUGIN_H
#define PUDU_IOS_PLUGIN_H

/* Native iOS plugin registry (opcode 209 / event 110). Third-party ObjC/C
   plugins include "pudu_plugin.h" and register via pudu_plugin_register(). */
#import <Foundation/Foundation.h>
#include <stdint.h>
#include <string.h>
#include "pudu_ios_events.h"
#include "pudu_ios_stream.h"

typedef void (*pudu_plugin_handler)(uint32_t tag, const char *method, const char *payload);

typedef struct {
  char name[64];
  pudu_plugin_handler handler;
} pudu_plugin_entry;

enum { PUDU_MAX_PLUGINS = 64 };
static pudu_plugin_entry pudu_plugins[PUDU_MAX_PLUGINS];
static uint32_t pudu_plugin_count = 0;

void pudu_plugin_register(const char *name, pudu_plugin_handler handler) {
  if (name == NULL || handler == NULL) return;
  for (uint32_t i = 0; i < pudu_plugin_count; i++) {
    if (strcmp(pudu_plugins[i].name, name) == 0) {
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

#endif
