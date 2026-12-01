#ifndef PUDU_IOS_MOTION_H
#define PUDU_IOS_MOTION_H

/* Animated groups. A group marked by ANIMATE animates the layout change a
   commit makes to its children with the platform spring, once per commit;
   with Reduce Motion on the change is applied at once. */
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include "pudu_ios_events.h"

static const char pudu_animated_key = 0;
static BOOL pudu_motion_pending;
static NSUInteger pudu_motion_runs;

static void pudu_motion_mark(UIView *group, BOOL on) {
  objc_setAssociatedObject(group, &pudu_animated_key, on ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

/* Notes that a commit placed or removed a child of `group`. */
static void pudu_motion_touch(UIView *group) {
  if (group != nil && objc_getAssociatedObject(group, &pudu_animated_key) != nil) pudu_motion_pending = YES;
}

/* At the end of a commit: animates the surface's layout if an animated
   group changed. */
static void pudu_motion_commit(UIView *surface) {
  if (!pudu_motion_pending) return;
  pudu_motion_pending = NO;
  if (UIAccessibilityIsReduceMotionEnabled()) {
    [surface layoutIfNeeded];
    return;
  }
  pudu_motion_runs++;
  [UIView animateWithDuration:0.35 delay:0 usingSpringWithDamping:0.85 initialSpringVelocity:0
                      options:UIViewAnimationOptionBeginFromCurrentState | UIViewAnimationOptionAllowUserInteraction
                   animations:^{ [surface layoutIfNeeded]; }
                   completion:nil];
}

/* Hardware-paced display-link frame ticks (ProMotion 120 Hz on iOS 15+). */
@interface PuduDisplayLink : NSObject
@property (strong, nonatomic) CADisplayLink *link;
@property (nonatomic) CFTimeInterval lastTimestamp;
@end
@implementation PuduDisplayLink
- (void)onTick:(CADisplayLink *)link {
  CFTimeInterval now = link.timestamp;
  double dtSec = self.lastTimestamp > 0.0 ? (now - self.lastTimestamp)
                                          : (link.targetTimestamp > now ? link.targetTimestamp - now : (1.0 / 60.0));
  self.lastTimestamp = now;
  int64_t dtRaw = (int64_t)(dtSec * 1000000.0);
  uint32_t dtMicros = dtRaw < 1 ? 1u : (dtRaw > 1000000 ? 1000000u : (uint32_t)dtRaw);
  int64_t tsMs = (int64_t)(now * 1000.0);
  int32_t high = (int32_t)(tsMs >> 32);
  int32_t low = (int32_t)(uint32_t)(tsMs & 0xffffffffLL);
  pudu_unqueue(PUDU_UI_TICK);
  pudu_queue_words(PUDU_UI_TICK, 0, nil, dtMicros, @[ @(high), @(low) ]);
}
- (void)stop {
  [self.link invalidate];
  self.link = nil;
  self.lastTimestamp = 0.0;
}
@end

static PuduDisplayLink *pudu_display_link;

static void pudu_frame_set(BOOL active, uint32_t preferredHz) {
  if (!active) {
    [pudu_display_link stop];
    pudu_unqueue(PUDU_UI_TICK);
    return;
  }
  if (pudu_display_link == nil) pudu_display_link = [PuduDisplayLink new];
  if (pudu_display_link.link == nil) {
    pudu_display_link.lastTimestamp = 0.0;
    CADisplayLink *link = [CADisplayLink displayLinkWithTarget:pudu_display_link selector:@selector(onTick:)];
    [link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    pudu_display_link.link = link;
  }
  if (@available(iOS 15.0, *)) {
    float maxHz = preferredHz == 0 ? 120.0f : (float)preferredHz;
    float minHz = maxHz >= 60.0f ? 60.0f : maxHz;
    pudu_display_link.link.preferredFrameRateRange = CAFrameRateRangeMake(minHz, maxHz, maxHz);
  }
}

#endif
