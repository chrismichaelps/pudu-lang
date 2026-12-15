#ifndef PUDU_IOS_SCENE_H
#define PUDU_IOS_SCENE_H

/* The scene as Pudu sees it: its size in points and size class per axis,
   reported as RESIZED whenever either changes, and lifecycle transitions
   reported as LIFECYCLE in the order the platform posts them. Layout adapts
   to these values, never to a device model. */
#import <UIKit/UIKit.h>
#include <math.h>
#include <stdint.h>
#include "pudu_ios_events.h"

enum { PUDU_LIFECYCLE_ACTIVE = 1, PUDU_LIFECYCLE_INACTIVE = 2, PUDU_LIFECYCLE_BACKGROUND = 3,
       PUDU_LIFECYCLE_FOREGROUND = 4 };

/* The size class code of a trait value: 1 compact, 2 regular. */
static int32_t pudu_size_class(UIUserInterfaceSizeClass value) {
  return value == UIUserInterfaceSizeClassRegular ? 2 : 1;
}

/* The status bar the program asked for: its style and whether it is hidden. */
static UIStatusBarStyle pudu_status_style = UIStatusBarStyleDefault;
static BOOL pudu_status_hidden = NO;
/* While on, the status bar and home indicator hide and every screen edge
   defers the system gesture to the program. */
static BOOL pudu_immersive = NO;

/* The root controller: it reports its view's size and size classes, and its
   safe-area insets, once laid out and again only when they change. It draws
   the status bar the program asked for; a navigation shown inside it defers
   to it, so the style holds on every page. */
@interface PuduRootController : UIViewController
@property (copy, nonatomic) NSArray<NSNumber *> *reported;
@property (copy, nonatomic) NSArray<NSNumber *> *inset;
@end
/* The orientations the root controller allows; ORIENTATION narrows it. */
static UIInterfaceOrientationMask pudu_orientation_mask = UIInterfaceOrientationMaskAll;

@implementation PuduRootController
- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  UIEdgeInsets safe = self.view.safeAreaInsets;
  NSArray<NSNumber *> *insets = @[
    @((int32_t)lround(safe.top)), @((int32_t)lround(safe.left)), @((int32_t)lround(safe.bottom)), @((int32_t)lround(safe.right)),
  ];
  if (self.view.bounds.size.width > 0 && ![insets isEqualToArray:self.inset]) {
    self.inset = insets;
    pudu_queue_words(PUDU_UI_INSETS, 0, nil, 0, insets);
  }
  CGSize size = self.view.bounds.size;
  NSArray<NSNumber *> *words = @[
    @((int32_t)lround(size.width)), @((int32_t)lround(size.height)),
    @(pudu_size_class(self.traitCollection.horizontalSizeClass)), @(pudu_size_class(self.traitCollection.verticalSizeClass)),
  ];
  if (size.width <= 0 || [words isEqualToArray:self.reported]) return;
  self.reported = words;
  pudu_queue_words(PUDU_UI_RESIZED, 0, nil, 0, words);
}
- (UIStatusBarStyle)preferredStatusBarStyle { return pudu_status_style; }
- (UIInterfaceOrientationMask)supportedInterfaceOrientations { return pudu_orientation_mask; }
- (BOOL)prefersStatusBarHidden { return pudu_status_hidden || pudu_immersive; }
- (BOOL)prefersHomeIndicatorAutoHidden { return pudu_immersive; }
- (UIRectEdge)preferredScreenEdgesDeferringSystemGestures { return pudu_immersive ? UIRectEdgeAll : UIRectEdgeNone; }
- (UIViewController *)childViewControllerForStatusBarStyle { return nil; }
- (UIViewController *)childViewControllerForStatusBarHidden { return nil; }
@end

static void pudu_plugin_dispatch_lifecycle(int state);

/* Lifecycle notifications and the code each reports. The system announces the
   foreground at launch as well; FOREGROUND reports a return from the background. */
static void pudu_observe_lifecycle(void) {
  __block BOOL away = NO;
  NSDictionary<NSNotificationName, NSNumber *> *phases = @{
    UIApplicationDidBecomeActiveNotification : @(PUDU_LIFECYCLE_ACTIVE),
    UIApplicationWillResignActiveNotification : @(PUDU_LIFECYCLE_INACTIVE),
    UIApplicationDidEnterBackgroundNotification : @(PUDU_LIFECYCLE_BACKGROUND),
    UIApplicationWillEnterForegroundNotification : @(PUDU_LIFECYCLE_FOREGROUND),
  };
  for (NSNotificationName name in phases) {
    uint32_t code = phases[name].unsignedIntValue;
    [NSNotificationCenter.defaultCenter addObserverForName:name object:nil queue:nil usingBlock:^(NSNotification *note) {
      (void)note;
      if (code == PUDU_LIFECYCLE_FOREGROUND && !away) return;
      if (code == PUDU_LIFECYCLE_BACKGROUND || code == PUDU_LIFECYCLE_FOREGROUND) away = code == PUDU_LIFECYCLE_BACKGROUND;
      pudu_plugin_dispatch_lifecycle((int)code);
      pudu_queue(PUDU_UI_LIFECYCLE, 0, nil, code);
    }];
  }
}

#endif
