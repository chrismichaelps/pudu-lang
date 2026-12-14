/* The window scene of the iOS host: the window the program is shown in, and
 * what the system opens the application with — links, universal links, quick
 * actions and restored state. Private to the host; included once. */
#ifndef PUDU_IOS_WINDOW_SCENE_H
#define PUDU_IOS_WINDOW_SCENE_H

/* Names the activity the system keeps for a scene it ends, and its key. */
static NSString *const pudu_kept_activity = @"org.pudu.kept";
static NSString *const pudu_kept_key = @"kept";

static void pudu_program_start(void);

static void pudu_open_link(NSURL *url) {
  if (url == nil) return;
  pudu_plugin_dispatch_open_url(url.absoluteString);
  pudu_queue(PUDU_UI_LINKED, 0, url.absoluteString, 0);
}

/* A universal link is a web page under one of the associated domains, handed
   over as a browsing activity. No other activity is one. */
static BOOL pudu_open_activity(NSUserActivity *activity) {
  if (![activity.activityType isEqualToString:NSUserActivityTypeBrowsingWeb] || activity.webpageURL == nil) return NO;
  pudu_open_link(activity.webpageURL);
  return YES;
}

static void pudu_open_shortcut(UIApplicationShortcutItem *item) {
  if (item != nil) pudu_queue(PUDU_UI_QUICK_ACTION, 0, item.type ?: @"", 0);
}

@interface PuduSceneDelegate : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end
@implementation PuduSceneDelegate
/* The system may disconnect a scene in the background and connect another
   later: the running program moves to the new window and is not started again. */
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
  if (![scene isKindOfClass:UIWindowScene.class]) return;
  static BOOL started = NO;
  self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
  self.window.rootViewController = pudu_alert_presenter;
  [self.window makeKeyAndVisible];
  pudu_available = pudu_available_area(pudu_surface);
  if (!started) {
    started = YES;
    pudu_program_start();
    id kept = session.stateRestorationActivity.userInfo[pudu_kept_key];
    if ([kept isKindOfClass:NSString.class]) pudu_queue(PUDU_UI_RESTORED, 0, kept, 0);
  }
  [self scene:scene openURLContexts:options.URLContexts];
  for (NSUserActivity *activity in options.userActivities) pudu_open_activity(activity);
  pudu_open_shortcut(options.shortcutItem);
}
- (void)scene:(UIScene *)scene openURLContexts:(NSSet<UIOpenURLContext *> *)contexts {
  (void)scene;
  for (UIOpenURLContext *context in contexts) pudu_open_link(context.URL);
}
- (void)scene:(UIScene *)scene continueUserActivity:(NSUserActivity *)activity {
  (void)scene;
  pudu_open_activity(activity);
}
- (void)windowScene:(UIWindowScene *)scene performActionForShortcutItem:(UIApplicationShortcutItem *)item
  completionHandler:(void (^)(BOOL))completionHandler {
  (void)scene;
  pudu_open_shortcut(item);
  completionHandler(YES);
}
/* Asked for when the application leaves the foreground, and offered back only
   after the system ended the application itself; a person quitting discards it. */
- (NSUserActivity *)stateRestorationActivityForScene:(UIScene *)scene {
  (void)scene;
  if (pudu_kept == nil) return nil;
  NSUserActivity *activity = [[NSUserActivity alloc] initWithActivityType:pudu_kept_activity];
  [activity addUserInfoEntriesFromDictionary:@{ pudu_kept_key : pudu_kept }];
  return activity;
}
@end

#endif
