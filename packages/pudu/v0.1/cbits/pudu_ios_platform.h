#ifndef PUDU_IOS_PLATFORM_H
#define PUDU_IOS_PLATFORM_H

/* Platform services for the iOS host:
   65  KEYBOARD         <- UIKeyboardWillChangeFrameNotification
   136 NET_QUERY        -> NWPathMonitor reachability (event 66)
   137 WS_OPEN          -> NSURLSessionWebSocketTask connect (event 67)
   138 WS_SEND          -> WebSocket text send
   139 WS_CLOSE         -> WebSocket close
   140 BIOMETRIC        -> LAContext FaceID/TouchID auth (event 68)
   141 NOTIFY           -> UNUserNotificationCenter local notification (event 69)
   142 SCREEN_CFG       -> idleTimerDisabled + UIScreen.brightness
   143 BLUR             -> UIVisualEffectView blur/vibrancy
   144 PERM_QUERY       -> unified permissions status (event 71)
   70  URL_OPENED       <- application:openURL:options: */
#import <UIKit/UIKit.h>
#import <LocalAuthentication/LocalAuthentication.h>
#import <Network/Network.h>
#import <UserNotifications/UserNotifications.h>
#include <math.h>
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_nodes.h"
#include "pudu_ios_stream.h"

static NSMutableDictionary<NSNumber *, NSURLSessionWebSocketTask *> *pudu_ws_tasks;
static nw_path_monitor_t pudu_net_monitor;
static uint32_t pudu_net_flags;

static void pudu_observe_keyboard(void) {
  [NSNotificationCenter.defaultCenter addObserverForName:UIKeyboardWillChangeFrameNotification
                                                  object:nil
                                                   queue:NSOperationQueue.mainQueue
                                              usingBlock:^(NSNotification *note) {
    CGRect endFrame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    double dur = [note.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue];
    CGFloat screenH = UIScreen.mainScreen.bounds.size.height;
    CGFloat visibleH = fmax(0.0, screenH - endFrame.origin.y);
    int32_t hMilli = (int32_t)lround(visibleH * 1000.0);
    int32_t durMs = (int32_t)lround(dur * 1000.0);
    pudu_queue_words(PUDU_UI_KEYBOARD, 0, nil, 0, @[ @(hMilli), @(durMs) ]);
  }];
}

static void pudu_start_net_monitor(void) {
  if (pudu_net_monitor != nil) return;
  pudu_net_monitor = nw_path_monitor_create();
  nw_path_monitor_set_update_handler(pudu_net_monitor, ^(nw_path_t path) {
    uint32_t f = 0;
    if (nw_path_get_status(path) == nw_path_status_satisfied) f |= 1u;
    if (nw_path_uses_interface_type(path, nw_interface_type_wifi)) f |= 2u;
    if (nw_path_uses_interface_type(path, nw_interface_type_cellular)) f |= 4u;
    if (nw_path_is_constrained(path)) f |= 8u;
    pudu_net_flags = f;
  });
  nw_path_monitor_set_queue(pudu_net_monitor, dispatch_get_main_queue());
  nw_path_monitor_start(pudu_net_monitor);
}

static void pudu_do_net_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  pudu_start_net_monitor();
  pudu_queue(PUDU_UI_NET_STATE, (NSInteger)tag, nil, pudu_net_flags);
}

static void pudu_ws_receive(uint32_t tag, NSURLSessionWebSocketTask *task) {
  [task receiveMessageWithCompletionHandler:^(NSURLSessionWebSocketMessage *msg, NSError *err) {
    dispatch_async(dispatch_get_main_queue(), ^{
      if (err != nil) {
        [pudu_ws_tasks removeObjectForKey:@(tag)];
        pudu_queue(PUDU_UI_WS_EVENT, (NSInteger)tag, err.localizedDescription ?: @"error", 3u);
        return;
      }
      NSString *text = msg.type == NSURLSessionWebSocketMessageTypeString ? (msg.string ?: @"") : @"";
      pudu_queue(PUDU_UI_WS_EVENT, (NSInteger)tag, text, 1u);
      if (pudu_ws_tasks[@(tag)] == task) pudu_ws_receive(tag, task);
    });
  }];
}

static void pudu_do_ws_open(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *raw = pudu_text(reader);
  NSURL *url = [NSURL URLWithString:raw];
  if (url == nil) {
    pudu_queue(PUDU_UI_WS_EVENT, (NSInteger)tag, @"invalid url", 3u);
    return;
  }
  if (pudu_ws_tasks == nil) pudu_ws_tasks = [NSMutableDictionary new];
  NSURLSessionWebSocketTask *task = [NSURLSession.sharedSession webSocketTaskWithURL:url];
  pudu_ws_tasks[@(tag)] = task;
  [task resume];
  pudu_queue(PUDU_UI_WS_EVENT, (NSInteger)tag, @"", 0u);
  pudu_ws_receive(tag, task);
}

static void pudu_do_ws_send(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *msg = pudu_text(reader);
  NSURLSessionWebSocketTask *task = pudu_ws_tasks[@(tag)];
  if (task == nil) {
    pudu_queue(PUDU_UI_WS_EVENT, (NSInteger)tag, @"not connected", 3u);
    return;
  }
  NSURLSessionWebSocketMessage *frame = [[NSURLSessionWebSocketMessage alloc] initWithString:msg];
  [task sendMessage:frame completionHandler:^(NSError *err) {
    if (err != nil) {
      dispatch_async(dispatch_get_main_queue(), ^{
        pudu_queue(PUDU_UI_WS_EVENT, (NSInteger)tag, err.localizedDescription ?: @"send failed", 3u);
      });
    }
  }];
}

static void pudu_do_ws_close(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t code = pudu_word(reader);
  NSURLSessionWebSocketTask *task = pudu_ws_tasks[@(tag)];
  [pudu_ws_tasks removeObjectForKey:@(tag)];
  if (task != nil) {
    [task cancelWithCloseCode:(NSURLSessionWebSocketCloseCode)code reason:nil];
  }
  pudu_queue(PUDU_UI_WS_EVENT, (NSInteger)tag, @"", 2u);
}

static void pudu_do_biometric(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *reason = pudu_text(reader);
  LAContext *ctx = [LAContext new];
  NSError *canErr = nil;
  if (![ctx canEvaluatePolicy:LAPolicyDeviceOwnerAuthenticationWithBiometrics error:&canErr]) {
    pudu_queue(PUDU_UI_BIOMETRIC_RESULT, (NSInteger)tag, canErr.localizedDescription ?: @"unavailable", 0u);
    return;
  }
  [ctx evaluatePolicy:LAPolicyDeviceOwnerAuthenticationWithBiometrics
      localizedReason:reason.length > 0 ? reason : @"Authenticate"
                reply:^(BOOL ok, NSError *err) {
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_BIOMETRIC_RESULT, (NSInteger)tag, ok ? @"" : (err.localizedDescription ?: @"failed"), ok ? 1u : 0u);
    });
  }];
}

static void pudu_do_notify(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t delaySec = pudu_word(reader);
  NSString *title = pudu_text(reader);
  NSString *body = pudu_text(reader);
  UNUserNotificationCenter *center = UNUserNotificationCenter.currentNotificationCenter;
  [center requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound)
                        completionHandler:^(BOOL granted, NSError *authErr) {
    if (!granted) {
      dispatch_async(dispatch_get_main_queue(), ^{
        pudu_queue(PUDU_UI_NOTIFY_RESULT, (NSInteger)tag, authErr.localizedDescription ?: @"denied", 0u);
      });
      return;
    }
    UNMutableNotificationContent *content = [UNMutableNotificationContent new];
    content.title = title;
    content.body = body;
    NSTimeInterval secs = delaySec > 0 ? (NSTimeInterval)delaySec : 1.0;
    UNTimeIntervalNotificationTrigger *trigger = [UNTimeIntervalNotificationTrigger triggerWithTimeInterval:secs repeats:NO];
    NSString *ident = [NSString stringWithFormat:@"pudu.notify.%u", tag];
    UNNotificationRequest *req = [UNNotificationRequest requestWithIdentifier:ident content:content trigger:trigger];
    [center addNotificationRequest:req withCompletionHandler:^(NSError *addErr) {
      dispatch_async(dispatch_get_main_queue(), ^{
        pudu_queue(PUDU_UI_NOTIFY_RESULT, (NSInteger)tag, addErr == nil ? @"" : addErr.localizedDescription, addErr == nil ? 1u : 0u);
      });
    }];
  }];
}

static void pudu_do_screen_cfg(pudu_reader *reader) {
  uint32_t keepAwake = pudu_word(reader);
  int32_t brightMilli = (int32_t)pudu_word(reader);
  UIApplication.sharedApplication.idleTimerDisabled = (keepAwake != 0);
  if (brightMilli >= 0) {
    CGFloat level = fmin(1.0, fmax(0.0, (CGFloat)brightMilli / 1000.0));
    UIScreen.mainScreen.brightness = level;
  }
}

static void pudu_do_blur(pudu_reader *reader) {
  uint32_t node = pudu_node_id(reader);
  uint32_t style = pudu_word(reader);
  if (style > 4) pudu_stream_defect("used unknown blur style", style);
  UIView *view = pudu_node_view(node);
  UIView *existing = [view viewWithTag:90143];
  [existing removeFromSuperview];
  if (style == 0) return;
  static const UIBlurEffectStyle styles[4] = {
    UIBlurEffectStyleSystemUltraThinMaterial, UIBlurEffectStyleSystemThinMaterial,
    UIBlurEffectStyleSystemMaterial, UIBlurEffectStyleSystemThickMaterial,
  };
  UIVisualEffectView *effectView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:styles[style - 1]]];
  effectView.tag = 90143;
  effectView.frame = view.bounds;
  effectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  effectView.userInteractionEnabled = NO;
  [view insertSubview:effectView atIndex:0];
}

static void pudu_do_perm_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t kind = pudu_word(reader);
  if (kind > 4) pudu_stream_defect("used unknown permission kind", kind);
  if (kind == 0) {
    [UNUserNotificationCenter.currentNotificationCenter getNotificationSettingsWithCompletionHandler:^(UNNotificationSettings *s) {
      uint32_t st = 0;
      if (s.authorizationStatus == UNAuthorizationStatusAuthorized || s.authorizationStatus == UNAuthorizationStatusProvisional) st = 1;
      else if (s.authorizationStatus == UNAuthorizationStatusDenied) st = 2;
      dispatch_async(dispatch_get_main_queue(), ^{
        pudu_queue(PUDU_UI_PERM_STATE, (NSInteger)tag, nil, st);
      });
    }];
    return;
  }
  /* Camera / Photos / Location / Microphone status without pulling extra media frameworks: undetermined by default. */
  pudu_queue(PUDU_UI_PERM_STATE, (NSInteger)tag, nil, 0u);
}

#endif
