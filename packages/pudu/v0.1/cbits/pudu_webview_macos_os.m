#import "pudu_webview_macos.h"
#import <LocalAuthentication/LocalAuthentication.h>

/* Target for tray button clicks and tray menu item selections. */
@interface PuduTrayTarget : NSObject
@property(nonatomic, copy) NSString *trayId;
- (void)clicked:(id)sender;
- (void)menuChosen:(NSMenuItem *)item;
@end

@implementation PuduTrayTarget
- (void)clicked:(id)sender {
  (void)sender;
  NSEvent *current = NSApp.currentEvent;
  NSString *button = @"primary";
  if (current != nil && current.type == NSEventTypeRightMouseUp) {
    button = @"secondary";
  } else if (current != nil && current.type == NSEventTypeOtherMouseUp) {
    button = @"middle";
  }
  [[PuduWebHost shared] event:@[ @"tray-click", self.trayId ?: @"", button ]];
}

- (void)menuChosen:(NSMenuItem *)item {
  [[PuduWebHost shared] event:@[ @"tray-menu", self.trayId ?: @"", item.representedObject ?: @"" ]];
}
@end

@interface PuduTrayEntry : NSObject
@property(nonatomic, strong) NSStatusItem *item;
@property(nonatomic, strong) PuduTrayTarget *target;
@end

@implementation PuduTrayEntry
@end

@interface PuduPowerObserver : NSObject
- (void)willSleep:(NSNotification *)note;
- (void)didWake:(NSNotification *)note;
- (void)screensSleep:(NSNotification *)note;
- (void)screensWake:(NSNotification *)note;
@end

@implementation PuduPowerObserver
- (void)willSleep:(NSNotification *)note { (void)note; [[PuduWebHost shared] event:@[ @"power", @"suspend" ]]; }
- (void)didWake:(NSNotification *)note { (void)note; [[PuduWebHost shared] event:@[ @"power", @"resume" ]]; }
- (void)screensSleep:(NSNotification *)note { (void)note; [[PuduWebHost shared] event:@[ @"power", @"lock" ]]; }
- (void)screensWake:(NSNotification *)note { (void)note; [[PuduWebHost shared] event:@[ @"power", @"unlock" ]]; }
@end

typedef int32_t (*PuduOsHandler)(PuduWebHost *host, pudu_field *fields, int count);
typedef int32_t (*PuduTrayVerbHandler)(PuduWebHost *host, NSString *trayId, PuduTrayEntry *entry, pudu_field *fields, int count);

typedef struct {
  const char *kind;
  int expectedCount;
  PuduOsHandler handler;
} PuduOsFactory;

typedef struct {
  const char *kind;
  int expectedCount;
  PuduTrayVerbHandler handler;
} PuduTrayFactory;

typedef struct {
  const char *kind;
  NSVisualEffectMaterial material;
} PuduVibrancyEntry;

static NSMutableDictionary<NSString *, PuduTrayEntry *> *pudu_trays;
static NSMutableSet<NSString *> *pudu_shortcuts;
static id pudu_global_shortcut_monitor;
static id pudu_local_shortcut_monitor;
static PuduPowerObserver *pudu_power_observer;
static BOOL pudu_power_watching;

static int32_t pudu_os_refuse(PuduWebHost *host, int32_t status, NSString *reason) {
  host.failure = reason;
  return status;
}

static NSString *pudu_event_chord(NSEvent *event) {
  NSString *chars = event.charactersIgnoringModifiers.lowercaseString;
  if (chars.length == 0) return nil;
  NSString *key = chars;
  if (event.keyCode == 49) key = @"space";
  else if (event.keyCode == 36) key = @"enter";
  else if (event.keyCode == 53) key = @"escape";
  else if (event.keyCode == 48) key = @"tab";
  NSEventModifierFlags flags = event.modifierFlags & NSEventModifierFlagDeviceIndependentFlagsMask;
  NSMutableArray<NSString *> *parts = [NSMutableArray array];
  if (flags & NSEventModifierFlagCommand) [parts addObject:@"cmd"];
  if (flags & NSEventModifierFlagControl) [parts addObject:@"ctrl"];
  if (flags & NSEventModifierFlagOption) [parts addObject:@"alt"];
  if (flags & NSEventModifierFlagShift) [parts addObject:@"shift"];
  [parts addObject:key];
  return [parts componentsJoinedByString:@"+"];
}

static void pudu_ensure_shortcut_monitors(void) {
  if (pudu_global_shortcut_monitor == nil) {
    pudu_global_shortcut_monitor = [NSEvent addGlobalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^(NSEvent *event) {
      NSString *chord = pudu_event_chord(event);
      if (chord != nil && [pudu_shortcuts containsObject:chord]) {
        [[PuduWebHost shared] event:@[ @"shortcut", chord ]];
      }
    }];
  }
  if (pudu_local_shortcut_monitor == nil) {
    pudu_local_shortcut_monitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *event) {
      NSString *chord = pudu_event_chord(event);
      if (chord != nil && [pudu_shortcuts containsObject:chord]) {
        [[PuduWebHost shared] event:@[ @"shortcut", chord ]];
      }
      return event;
    }];
  }
}

static NSMenu *pudu_build_tray_menu(PuduWebHost *host, PuduTrayTarget *target, NSString *encoded, int32_t *status) {
  if (encoded.length == 0) {
    *status = PUDU_WEBVIEW_DONE;
    return nil;
  }
  NSMenu *root = [[NSMenu alloc] init];
  NSMutableArray<NSMenu *> *open = [NSMutableArray arrayWithObject:root];
  for (NSString *line in [encoded componentsSeparatedByString:@"\n"]) {
    if (line.length == 0) continue;
    NSArray<NSString *> *parts = [line componentsSeparatedByString:@"\t"];
    NSInteger depth = parts.count > 1 ? parts[1].integerValue : -1;
    if (depth < 0 || depth >= (NSInteger)open.count) {
      *status = pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"tray menu line out of place");
      return nil;
    }
    while ((NSInteger)open.count > depth + 1) [open removeLastObject];
    NSMenu *parent = open.lastObject;
    if ([parts[0] isEqualToString:@"menu"] && parts.count == 3) {
      NSMenu *sub = [[NSMenu alloc] initWithTitle:parts[2]];
      NSMenuItem *holder = [[NSMenuItem alloc] initWithTitle:parts[2] action:nil keyEquivalent:@""];
      holder.submenu = sub;
      [parent addItem:holder];
      [open addObject:sub];
    } else if ([parts[0] isEqualToString:@"item"] && parts.count == 5) {
      NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:parts[4] action:@selector(menuChosen:) keyEquivalent:@""];
      item.target = target;
      item.representedObject = parts[2];
      [parent addItem:item];
    } else if ([parts[0] isEqualToString:@"separator"] && parts.count == 2) {
      [parent addItem:[NSMenuItem separatorItem]];
    } else {
      *status = pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"malformed tray menu line");
      return nil;
    }
  }
  *status = PUDU_WEBVIEW_DONE;
  return root;
}

static void pudu_apply_tray_icon(NSStatusItem *item, NSString *b64) {
  if (b64.length == 0) {
    item.button.image = nil;
    return;
  }
  NSData *raw = [[NSData alloc] initWithBase64EncodedString:b64 options:0];
  if (raw == nil) return;
  NSImage *image = [[NSImage alloc] initWithData:raw];
  if (image != nil) {
    image.size = NSMakeSize(18, 18);
    item.button.image = image;
  }
}

/* Tray verb factories. */
static int32_t pudu_tray_title(PuduWebHost *host, NSString *trayId, PuduTrayEntry *entry, pudu_field *fields, int count) {
  (void)host; (void)trayId; (void)count;
  entry.item.button.title = pudu_field_string(fields[3]);
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_tray_tooltip(PuduWebHost *host, NSString *trayId, PuduTrayEntry *entry, pudu_field *fields, int count) {
  (void)host; (void)trayId; (void)count;
  entry.item.button.toolTip = pudu_field_string(fields[3]);
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_tray_icon(PuduWebHost *host, NSString *trayId, PuduTrayEntry *entry, pudu_field *fields, int count) {
  (void)host; (void)trayId; (void)count;
  pudu_apply_tray_icon(entry.item, pudu_field_string(fields[3]));
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_tray_menu(PuduWebHost *host, NSString *trayId, PuduTrayEntry *entry, pudu_field *fields, int count) {
  (void)trayId; (void)count;
  int32_t menuStatus = PUDU_WEBVIEW_DONE;
  NSMenu *menu = pudu_build_tray_menu(host, entry.target, pudu_field_string(fields[3]), &menuStatus);
  if (menuStatus != PUDU_WEBVIEW_DONE) return menuStatus;
  entry.item.menu = menu;
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_tray_destroy(PuduWebHost *host, NSString *trayId, PuduTrayEntry *entry, pudu_field *fields, int count) {
  (void)host; (void)fields; (void)count;
  [[NSStatusBar systemStatusBar] removeStatusItem:entry.item];
  [pudu_trays removeObjectForKey:trayId];
  return PUDU_WEBVIEW_DONE;
}

static const PuduTrayFactory PUDU_TRAY_FACTORIES[] = {
  { "title", 4, pudu_tray_title },
  { "tooltip", 4, pudu_tray_tooltip },
  { "icon", 4, pudu_tray_icon },
  { "menu", 4, pudu_tray_menu },
  { "destroy", 3, pudu_tray_destroy },
};

static int32_t pudu_tray_command(PuduWebHost *host, pudu_field *fields, int count) {
  if (count < 3) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"a tray record is too short");
  if (pudu_trays == nil) pudu_trays = [NSMutableDictionary dictionary];
  NSString *trayId = pudu_field_string(fields[1]);
  if (trayId.length == 0) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"tray id is empty");
  if (pudu_field_is(fields[2], "create") && count == 7) {
    PuduTrayEntry *existing = pudu_trays[trayId];
    if (existing != nil) {
      [[NSStatusBar systemStatusBar] removeStatusItem:existing.item];
      [pudu_trays removeObjectForKey:trayId];
    }
    NSStatusItem *statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    PuduTrayTarget *target = [[PuduTrayTarget alloc] init];
    target.trayId = trayId;
    statusItem.button.title = pudu_field_string(fields[3]);
    statusItem.button.toolTip = pudu_field_string(fields[4]);
    pudu_apply_tray_icon(statusItem, pudu_field_string(fields[5]));
    int32_t menuStatus = PUDU_WEBVIEW_DONE;
    NSMenu *menu = pudu_build_tray_menu(host, target, pudu_field_string(fields[6]), &menuStatus);
    if (menuStatus != PUDU_WEBVIEW_DONE) {
      [[NSStatusBar systemStatusBar] removeStatusItem:statusItem];
      return menuStatus;
    }
    statusItem.menu = menu;
    statusItem.button.target = target;
    statusItem.button.action = @selector(clicked:);
    [statusItem.button sendActionOn:(NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp)];
    PuduTrayEntry *entry = [[PuduTrayEntry alloc] init];
    entry.item = statusItem;
    entry.target = target;
    pudu_trays[trayId] = entry;
    return PUDU_WEBVIEW_DONE;
  }
  PuduTrayEntry *entry = pudu_trays[trayId];
  if (entry == nil) return pudu_os_refuse(host, PUDU_WEBVIEW_UNKNOWN, @"unknown tray id");
  for (size_t i = 0; i < sizeof(PUDU_TRAY_FACTORIES) / sizeof(PUDU_TRAY_FACTORIES[0]); ++i) {
    if (pudu_field_is(fields[2], PUDU_TRAY_FACTORIES[i].kind) && count == PUDU_TRAY_FACTORIES[i].expectedCount) {
      return PUDU_TRAY_FACTORIES[i].handler(host, trayId, entry, fields, count);
    }
  }
  return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"unknown tray command");
}

/* Shortcut verb factories. */
static int32_t pudu_shortcut_register(PuduWebHost *host, pudu_field *fields, int count) {
  (void)host; (void)count;
  [pudu_shortcuts addObject:pudu_field_string(fields[2])];
  pudu_ensure_shortcut_monitors();
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_shortcut_unregister(PuduWebHost *host, pudu_field *fields, int count) {
  (void)host; (void)count;
  [pudu_shortcuts removeObject:pudu_field_string(fields[2])];
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_shortcut_clear(PuduWebHost *host, pudu_field *fields, int count) {
  (void)host; (void)fields; (void)count;
  [pudu_shortcuts removeAllObjects];
  return PUDU_WEBVIEW_DONE;
}

static const PuduOsFactory PUDU_SHORTCUT_FACTORIES[] = {
  { "register", 3, pudu_shortcut_register },
  { "unregister", 3, pudu_shortcut_unregister },
  { "clear", 2, pudu_shortcut_clear },
};

static int32_t pudu_shortcut_command(PuduWebHost *host, pudu_field *fields, int count) {
  if (count < 2) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"a shortcut record is too short");
  if (pudu_shortcuts == nil) pudu_shortcuts = [NSMutableSet set];
  for (size_t i = 0; i < sizeof(PUDU_SHORTCUT_FACTORIES) / sizeof(PUDU_SHORTCUT_FACTORIES[0]); ++i) {
    if (pudu_field_is(fields[1], PUDU_SHORTCUT_FACTORIES[i].kind) && count == PUDU_SHORTCUT_FACTORIES[i].expectedCount) {
      return PUDU_SHORTCUT_FACTORIES[i].handler(host, fields, count);
    }
  }
  return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"unknown shortcut command");
}

/* System verb factories. */
static int32_t pudu_sys_clip_read(PuduWebHost *host, pudu_field *fields, int count) {
  (void)count;
  NSString *ticket = pudu_field_string(fields[2]);
  NSString *text = [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString] ?: @"";
  [host event:@[ @"clipboard", ticket, text ]];
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_sys_clip_write(PuduWebHost *host, pudu_field *fields, int count) {
  (void)host; (void)count;
  NSPasteboard *pb = [NSPasteboard generalPasteboard];
  [pb clearContents];
  [pb setString:pudu_field_string(fields[2]) forType:NSPasteboardTypeString];
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_sys_clip_write_html(PuduWebHost *host, pudu_field *fields, int count) {
  (void)host; (void)count;
  NSPasteboard *pb = [NSPasteboard generalPasteboard];
  [pb clearContents];
  [pb setString:pudu_field_string(fields[2]) forType:NSPasteboardTypeHTML];
  [pb setString:pudu_field_string(fields[3]) forType:NSPasteboardTypeString];
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_sys_clip_clear(PuduWebHost *host, pudu_field *fields, int count) {
  (void)host; (void)fields; (void)count;
  [[NSPasteboard generalPasteboard] clearContents];
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_sys_displays(PuduWebHost *host, pudu_field *fields, int count) {
  (void)count;
  NSString *ticket = pudu_field_string(fields[2]);
  NSArray<NSScreen *> *screens = [NSScreen screens];
  NSMutableArray<NSString *> *rows = [NSMutableArray array];
  NSUInteger index = 0;
  for (NSScreen *screen in screens) {
    NSRect f = screen.frame;
    NSRect v = screen.visibleFrame;
    NSInteger scale = (NSInteger)llround(screen.backingScaleFactor * 1000.0);
    NSInteger hz = 60;
    if (@available(macOS 12.0, *)) hz = screen.maximumFramesPerSecond;
    NSString *name = @"Display";
    if (@available(macOS 10.15, *)) name = screen.localizedName ?: @"Display";
    NSString *row = [NSString stringWithFormat:@"%lu\t%@\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%d",
                     (unsigned long)index, name,
                     (long)f.origin.x, (long)f.origin.y, (long)f.size.width, (long)f.size.height,
                     (long)v.origin.x, (long)v.origin.y, (long)v.size.width, (long)v.size.height,
                     (long)scale, (long)hz, index == 0 ? 1 : 0];
    [rows addObject:row];
    index += 1;
  }
  [host event:@[ @"displays", ticket, [rows componentsJoinedByString:@"\n"] ]];
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_sys_power_watch(PuduWebHost *host, pudu_field *fields, int count) {
  (void)host; (void)count;
  BOOL enable = pudu_field_is(fields[2], "1");
  NSNotificationCenter *nc = [[NSWorkspace sharedWorkspace] notificationCenter];
  if (enable && !pudu_power_watching) {
    if (pudu_power_observer == nil) pudu_power_observer = [[PuduPowerObserver alloc] init];
    [nc addObserver:pudu_power_observer selector:@selector(willSleep:) name:NSWorkspaceWillSleepNotification object:nil];
    [nc addObserver:pudu_power_observer selector:@selector(didWake:) name:NSWorkspaceDidWakeNotification object:nil];
    [nc addObserver:pudu_power_observer selector:@selector(screensSleep:) name:NSWorkspaceScreensDidSleepNotification object:nil];
    [nc addObserver:pudu_power_observer selector:@selector(screensWake:) name:NSWorkspaceScreensDidWakeNotification object:nil];
    pudu_power_watching = YES;
  } else if (!enable && pudu_power_watching) {
    [nc removeObserver:pudu_power_observer];
    pudu_power_watching = NO;
  }
  return PUDU_WEBVIEW_DONE;
}

/* The text travels as arguments, so nothing in it is read as script. */
static NSArray<NSString *> *pudu_notify_arguments(NSString *title, NSString *body, NSString *subtitle, BOOL sound) {
  NSString *show = @"display notification (item 1 of argv) with title (item 2 of argv) subtitle (item 3 of argv)";
  if (sound) show = [show stringByAppendingString:@" sound name \"default\""];
  return @[ @"-e", @"on run argv", @"-e", show, @"-e", @"end run", @"--", body, title, subtitle ];
}

static int32_t pudu_sys_notify(PuduWebHost *host, pudu_field *fields, int count) {
  (void)host; (void)count;
  NSTask *task = [[NSTask alloc] init];
  task.launchPath = @"/usr/bin/osascript";
  task.arguments = pudu_notify_arguments(pudu_field_string(fields[3]) ?: @"", pudu_field_string(fields[4]) ?: @"",
                                         pudu_field_string(fields[5]) ?: @"", pudu_field_is(fields[6], "1"));
  @try { [task launch]; } @catch (NSException *ignored) { (void)ignored; }
  return PUDU_WEBVIEW_DONE;
}

/* Each LocalAuthentication error the device-owner policy can answer, and the
   outcome word it means; any other error is a failed verification. */
typedef struct {
  LAError code;
  const char *outcome;
} PuduVerifyOutcome;

static const PuduVerifyOutcome PUDU_VERIFY_OUTCOMES[] = {
  { LAErrorUserCancel, "cancelled" },
  { LAErrorSystemCancel, "cancelled" },
  { LAErrorAppCancel, "cancelled" },
  { LAErrorUserFallback, "cancelled" },
  { LAErrorPasscodeNotSet, "unavailable" },
  { LAErrorBiometryNotAvailable, "unavailable" },
  { LAErrorBiometryNotEnrolled, "unavailable" },
  { LAErrorNotInteractive, "unavailable" },
};

static NSString *pudu_verify_outcome(NSError *error) {
  for (size_t i = 0; i < sizeof(PUDU_VERIFY_OUTCOMES) / sizeof(PUDU_VERIFY_OUTCOMES[0]); ++i) {
    if (error.code == PUDU_VERIFY_OUTCOMES[i].code) return @(PUDU_VERIFY_OUTCOMES[i].outcome);
  }
  return @"failed";
}

/* The device-owner policy tries biometrics and falls back to the account
   password. LocalAuthentication replies on a queue of its own; the outcome is
   recorded on the main thread, where the event buffer is owned. */
static int32_t pudu_sys_verify(PuduWebHost *host, pudu_field *fields, int count) {
  (void)count;
  NSString *ticket = pudu_field_string(fields[2]);
  NSString *reason = pudu_field_string(fields[3]);
  if (reason.length == 0) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"a verification needs a reason");
  LAContext *context = [LAContext new];
  NSError *unable = nil;
  if (![context canEvaluatePolicy:LAPolicyDeviceOwnerAuthentication error:&unable]) {
    [host event:@[ @"verified", ticket, @"unavailable" ]];
    return PUDU_WEBVIEW_DONE;
  }
  [context evaluatePolicy:LAPolicyDeviceOwnerAuthentication
          localizedReason:reason
                    reply:^(BOOL success, NSError *error) {
                      NSString *outcome = success ? @"verified" : pudu_verify_outcome(error);
                      dispatch_async(dispatch_get_main_queue(), ^{
                        [host event:@[ @"verified", ticket, outcome ]];
                      });
                    }];
  return PUDU_WEBVIEW_DONE;
}

static const PuduOsFactory PUDU_SYSTEM_FACTORIES[] = {
  { "clipboard-read", 3, pudu_sys_clip_read },
  { "verify", 4, pudu_sys_verify },
  { "clipboard-write", 3, pudu_sys_clip_write },
  { "clipboard-write-html", 4, pudu_sys_clip_write_html },
  { "clipboard-clear", 2, pudu_sys_clip_clear },
  { "displays", 3, pudu_sys_displays },
  { "power-watch", 3, pudu_sys_power_watch },
  { "notify", 7, pudu_sys_notify },
};

static int32_t pudu_system_command(PuduWebHost *host, pudu_field *fields, int count) {
  if (count < 2) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"a system record is too short");
  for (size_t i = 0; i < sizeof(PUDU_SYSTEM_FACTORIES) / sizeof(PUDU_SYSTEM_FACTORIES[0]); ++i) {
    if (pudu_field_is(fields[1], PUDU_SYSTEM_FACTORIES[i].kind) && count == PUDU_SYSTEM_FACTORIES[i].expectedCount) {
      return PUDU_SYSTEM_FACTORIES[i].handler(host, fields, count);
    }
  }
  return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"unknown system command");
}

static const PuduOsFactory PUDU_OS_FACTORIES[] = {
  { "tray", 0, pudu_tray_command },
  { "shortcut", 0, pudu_shortcut_command },
  { "system", 0, pudu_system_command },
};

@interface PuduDeepLinkObserver : NSObject
@property(nonatomic, weak) PuduWebHost *host;
- (void)handleGetURL:(NSAppleEventDescriptor *)event withReplyEvent:(NSAppleEventDescriptor *)reply;
@end

@implementation PuduDeepLinkObserver
- (void)handleGetURL:(NSAppleEventDescriptor *)event withReplyEvent:(NSAppleEventDescriptor *)reply {
  (void)reply;
  NSString *url = [[event paramDescriptorForKeyword:keyDirectObject] stringValue];
  if (url != nil && url.length > 0) {
    [self.host event:@[ @"deep-link", url ]];
  }
}
@end

static PuduDeepLinkObserver *pudu_deep_link_observer;

void pudu_webview_os_init(PuduWebHost *host) {
  if (pudu_deep_link_observer != nil) return;
  pudu_deep_link_observer = [[PuduDeepLinkObserver alloc] init];
  pudu_deep_link_observer.host = host;
  [[NSAppleEventManager sharedAppleEventManager] setEventHandler:pudu_deep_link_observer
                                                     andSelector:@selector(handleGetURL:withReplyEvent:)
                                                   forEventClass:kInternetEventClass
                                                      andEventID:kAEGetURL];
}

int32_t pudu_webview_os_command(PuduWebHost *host, pudu_field *fields, int count) {
  pudu_webview_os_init(host);
  for (size_t i = 0; i < sizeof(PUDU_OS_FACTORIES) / sizeof(PUDU_OS_FACTORIES[0]); ++i) {
    if (pudu_field_is(fields[0], PUDU_OS_FACTORIES[i].kind)) {
      return PUDU_OS_FACTORIES[i].handler(host, fields, count);
    }
  }
  return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"unknown os record");
}

static const PuduVibrancyEntry PUDU_VIBRANCY_TABLE[] = {
  { "sidebar", NSVisualEffectMaterialSidebar },
  { "hud", NSVisualEffectMaterialHUDWindow },
  { "popover", NSVisualEffectMaterialPopover },
  { "sheet", NSVisualEffectMaterialSheet },
  { "under-window", NSVisualEffectMaterialUnderWindowBackground },
};

int32_t pudu_webview_window_vibrancy(PuduWebHost *host, PuduWebWindow *owner, NSString *kind) {
  NSView *content = owner.window.contentView;
  NSVisualEffectView *existing = nil;
  for (NSView *sub in content.subviews) {
    if ([sub isKindOfClass:[NSVisualEffectView class]]) {
      existing = (NSVisualEffectView *)sub;
      break;
    }
  }
  if ([kind isEqualToString:@"none"]) {
    [existing removeFromSuperview];
    return PUDU_WEBVIEW_DONE;
  }
  BOOL found = NO;
  NSVisualEffectMaterial material = NSVisualEffectMaterialSidebar;
  const char *raw = kind.UTF8String;
  for (size_t i = 0; i < sizeof(PUDU_VIBRANCY_TABLE) / sizeof(PUDU_VIBRANCY_TABLE[0]); ++i) {
    if (raw != NULL && strcmp(raw, PUDU_VIBRANCY_TABLE[i].kind) == 0) {
      material = PUDU_VIBRANCY_TABLE[i].material;
      found = YES;
      break;
    }
  }
  if (!found) {
    return pudu_os_refuse(host, PUDU_WEBVIEW_UNSUPPORTED, @"vibrancy material is not supported on macOS");
  }
  if (existing == nil) {
    existing = [[NSVisualEffectView alloc] initWithFrame:content.bounds];
    existing.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    existing.blendingMode = NSVisualEffectBlendingModeBehindWindow;
    existing.state = NSVisualEffectStateFollowsWindowActiveState;
    [content addSubview:existing positioned:NSWindowBelow relativeTo:nil];
  }
  existing.material = material;
  owner.window.opaque = NO;
  owner.window.backgroundColor = [NSColor clearColor];
  return PUDU_WEBVIEW_DONE;
}
