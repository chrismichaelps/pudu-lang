#import "pudu_webview_macos.h"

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
  if (chars.length == 0) {
    return nil;
  }
  NSString *key = chars;
  if ([chars isEqualToString:@" "]) {
    key = @"space";
  } else if (event.keyCode == 36) {
    key = @"enter";
  } else if (event.keyCode == 53) {
    key = @"escape";
  } else if (event.keyCode == 48) {
    key = @"tab";
  }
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

static int32_t pudu_tray_command(PuduWebHost *host, pudu_field *fields, int count) {
  if (count < 3) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"a tray record is too short");
  if (pudu_trays == nil) pudu_trays = [NSMutableDictionary dictionary];
  NSString *trayId = pudu_field_string(fields[1]);
  NSString *verb = pudu_field_string(fields[2]);
  if (trayId.length == 0) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"tray id is empty");
  if ([verb isEqualToString:@"create"] && count == 7) {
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
  if ([verb isEqualToString:@"title"] && count == 4) {
    entry.item.button.title = pudu_field_string(fields[3]);
  } else if ([verb isEqualToString:@"tooltip"] && count == 4) {
    entry.item.button.toolTip = pudu_field_string(fields[3]);
  } else if ([verb isEqualToString:@"icon"] && count == 4) {
    pudu_apply_tray_icon(entry.item, pudu_field_string(fields[3]));
  } else if ([verb isEqualToString:@"menu"] && count == 4) {
    int32_t menuStatus = PUDU_WEBVIEW_DONE;
    NSMenu *menu = pudu_build_tray_menu(host, entry.target, pudu_field_string(fields[3]), &menuStatus);
    if (menuStatus != PUDU_WEBVIEW_DONE) return menuStatus;
    entry.item.menu = menu;
  } else if ([verb isEqualToString:@"destroy"] && count == 3) {
    [[NSStatusBar systemStatusBar] removeStatusItem:entry.item];
    [pudu_trays removeObjectForKey:trayId];
  } else {
    return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"unknown tray command");
  }
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_shortcut_command(PuduWebHost *host, pudu_field *fields, int count) {
  if (count < 2) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"a shortcut record is too short");
  if (pudu_shortcuts == nil) pudu_shortcuts = [NSMutableSet set];
  NSString *verb = pudu_field_string(fields[1]);
  if ([verb isEqualToString:@"register"] && count == 3) {
    [pudu_shortcuts addObject:pudu_field_string(fields[2])];
    pudu_ensure_shortcut_monitors();
  } else if ([verb isEqualToString:@"unregister"] && count == 3) {
    [pudu_shortcuts removeObject:pudu_field_string(fields[2])];
  } else if ([verb isEqualToString:@"clear"] && count == 2) {
    [pudu_shortcuts removeAllObjects];
  } else {
    return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"unknown shortcut command");
  }
  return PUDU_WEBVIEW_DONE;
}

static int32_t pudu_system_command(PuduWebHost *host, pudu_field *fields, int count) {
  if (count < 2) return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"a system record is too short");
  NSString *verb = pudu_field_string(fields[1]);
  if ([verb isEqualToString:@"clipboard-read"] && count == 3) {
    NSString *ticket = pudu_field_string(fields[2]);
    NSString *text = [[NSPasteboard generalPasteboard] stringForType:NSPasteboardTypeString] ?: @"";
    [host event:@[ @"clipboard", ticket, text ]];
  } else if ([verb isEqualToString:@"clipboard-write"] && count == 3) {
    NSPasteboard *pb = [NSPasteboard generalPasteboard];
    [pb clearContents];
    [pb setString:pudu_field_string(fields[2]) forType:NSPasteboardTypeString];
  } else if ([verb isEqualToString:@"clipboard-write-html"] && count == 4) {
    NSPasteboard *pb = [NSPasteboard generalPasteboard];
    [pb clearContents];
    [pb setString:pudu_field_string(fields[2]) forType:NSPasteboardTypeHTML];
    [pb setString:pudu_field_string(fields[3]) forType:NSPasteboardTypeString];
  } else if ([verb isEqualToString:@"clipboard-clear"] && count == 2) {
    [[NSPasteboard generalPasteboard] clearContents];
  } else if ([verb isEqualToString:@"displays"] && count == 3) {
    NSString *ticket = pudu_field_string(fields[2]);
    NSArray<NSScreen *> *screens = [NSScreen screens];
    NSMutableArray<NSString *> *rows = [NSMutableArray array];
    NSUInteger index = 0;
    for (NSScreen *screen in screens) {
      NSRect f = screen.frame;
      NSRect v = screen.visibleFrame;
      NSInteger scale = (NSInteger)llround(screen.backingScaleFactor * 1000.0);
      NSInteger hz = 60;
      if (@available(macOS 12.0, *)) {
        hz = screen.maximumFramesPerSecond;
      }
      NSString *name = @"Display";
      if (@available(macOS 10.15, *)) {
        name = screen.localizedName ?: @"Display";
      }
      NSString *row = [NSString stringWithFormat:@"%lu\t%@\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%ld\t%d",
                       (unsigned long)index, name,
                       (long)f.origin.x, (long)f.origin.y, (long)f.size.width, (long)f.size.height,
                       (long)v.origin.x, (long)v.origin.y, (long)v.size.width, (long)v.size.height,
                       (long)scale, (long)hz, index == 0 ? 1 : 0];
      [rows addObject:row];
      index += 1;
    }
    [host event:@[ @"displays", ticket, [rows componentsJoinedByString:@"\n"] ]];
  } else if ([verb isEqualToString:@"power-watch"] && count == 3) {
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
  } else if ([verb isEqualToString:@"notify"] && count == 7) {
    /* Delivered non-blockingly; works in unsigned dev binaries without bundle id. */
    NSString *title = [pudu_field_string(fields[3]) stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
    NSString *body = [pudu_field_string(fields[4]) stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
    NSString *subtitle = [pudu_field_string(fields[5]) stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
    BOOL sound = pudu_field_is(fields[6], "1");
    NSString *script = [NSString stringWithFormat:@"display notification \"%@\" with title \"%@\" subtitle \"%@\"%@",
                        body, title, subtitle, sound ? @" sound name \"default\"" : @""];
    NSTask *task = [[NSTask alloc] init];
    task.launchPath = @"/usr/bin/osascript";
    task.arguments = @[ @"-e", script ];
    @try {
      [task launch];
    } @catch (NSException *ignored) {
      (void)ignored;
    }
  } else {
    return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"unknown system command");
  }
  return PUDU_WEBVIEW_DONE;
}

int32_t pudu_webview_os_command(PuduWebHost *host, pudu_field *fields, int count) {
  if (pudu_field_is(fields[0], "tray")) return pudu_tray_command(host, fields, count);
  if (pudu_field_is(fields[0], "shortcut")) return pudu_shortcut_command(host, fields, count);
  if (pudu_field_is(fields[0], "system")) return pudu_system_command(host, fields, count);
  return pudu_os_refuse(host, PUDU_WEBVIEW_MALFORMED, @"unknown os record");
}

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
  NSVisualEffectMaterial material;
  if ([kind isEqualToString:@"sidebar"]) {
    material = NSVisualEffectMaterialSidebar;
  } else if ([kind isEqualToString:@"hud"]) {
    material = NSVisualEffectMaterialHUDWindow;
  } else if ([kind isEqualToString:@"popover"]) {
    material = NSVisualEffectMaterialPopover;
  } else if ([kind isEqualToString:@"sheet"]) {
    material = NSVisualEffectMaterialSheet;
  } else if ([kind isEqualToString:@"under-window"]) {
    material = NSVisualEffectMaterialUnderWindowBackground;
  } else {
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
