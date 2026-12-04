#ifndef PUDU_IOS_GESTURE_H
#define PUDU_IOS_GESTURE_H

/* Gesture recognizers a Pudu control carries. Each recognizer reports one
   event: kind GESTURED with the wrapper's tag, the recognizer's bit as
   detail, and its phase and values as words. A swipe carries one recognizer
   per direction. */
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#include <math.h>
#include <stdint.h>
#include "pudu_ios_events.h"

enum { PUDU_GESTURE_PRESS = 1, PUDU_GESTURE_PAN = 2, PUDU_GESTURE_PINCH = 4, PUDU_GESTURE_ROTATION = 8,
       PUDU_GESTURE_SWIPE = 16, PUDU_GESTURE_TOUCH = 32, PUDU_GESTURE_DOUBLE_TAP = 64, PUDU_GESTURE_HOVER = 128 };
enum { PUDU_PHASE_BEGAN = 1, PUDU_PHASE_CHANGED = 2, PUDU_PHASE_ENDED = 3, PUDU_PHASE_CANCELLED = 4 };

/* Reports a gesture the way a recognizer does. */
static void pudu_gesture_fire(NSInteger tag, uint32_t bit, int32_t first, int32_t second, int32_t third) {
  pudu_queue_words(PUDU_UI_GESTURED, tag, nil, bit, @[ @(first), @(second), @(third) ]);
}

/* The phase code of a recognizer state, or zero for states never reported. */
static int32_t pudu_gesture_phase(UIGestureRecognizerState state) {
  static const int32_t phases[] = {
    [UIGestureRecognizerStateBegan] = PUDU_PHASE_BEGAN, [UIGestureRecognizerStateChanged] = PUDU_PHASE_CHANGED,
    [UIGestureRecognizerStateEnded] = PUDU_PHASE_ENDED, [UIGestureRecognizerStateCancelled] = PUDU_PHASE_CANCELLED,
  };
  return (NSUInteger)state < sizeof phases / sizeof phases[0] ? phases[state] : 0;
}

@interface PuduGestureTarget : NSObject
@property (nonatomic) NSInteger tag;
@end
@implementation PuduGestureTarget
- (void)pressed:(UILongPressGestureRecognizer *)recognizer {
  int32_t phase = pudu_gesture_phase(recognizer.state);
  if (phase != 0) pudu_gesture_fire(self.tag, PUDU_GESTURE_PRESS, phase, 0, 0);
}
- (void)touched:(UILongPressGestureRecognizer *)recognizer {
  int32_t phase = pudu_gesture_phase(recognizer.state);
  if (phase != 0) pudu_gesture_fire(self.tag, PUDU_GESTURE_TOUCH, phase, 0, 0);
}
- (void)panned:(UIPanGestureRecognizer *)recognizer {
  CGPoint moved = [recognizer translationInView:recognizer.view];
  int32_t phase = pudu_gesture_phase(recognizer.state);
  if (phase != 0) pudu_gesture_fire(self.tag, PUDU_GESTURE_PAN, phase, (int32_t)lround(moved.x), (int32_t)lround(moved.y));
}
- (void)pinched:(UIPinchGestureRecognizer *)recognizer {
  int32_t phase = pudu_gesture_phase(recognizer.state);
  if (phase != 0) pudu_gesture_fire(self.tag, PUDU_GESTURE_PINCH, phase, (int32_t)lround(recognizer.scale * 1000), 0);
}
- (void)rotated:(UIRotationGestureRecognizer *)recognizer {
  int32_t phase = pudu_gesture_phase(recognizer.state);
  if (phase != 0) pudu_gesture_fire(self.tag, PUDU_GESTURE_ROTATION, phase, (int32_t)lround(recognizer.rotation * 1000), 0);
}
- (void)swiped:(UISwipeGestureRecognizer *)recognizer {
  static const int32_t directions[] = {
    [UISwipeGestureRecognizerDirectionLeft] = 1, [UISwipeGestureRecognizerDirectionRight] = 2,
    [UISwipeGestureRecognizerDirectionUp] = 3, [UISwipeGestureRecognizerDirectionDown] = 4,
  };
  pudu_gesture_fire(self.tag, PUDU_GESTURE_SWIPE, directions[recognizer.direction], 0, 0);
}
- (void)doubleTapped:(UITapGestureRecognizer *)recognizer {
  (void)recognizer;
  pudu_gesture_fire(self.tag, PUDU_GESTURE_DOUBLE_TAP, PUDU_PHASE_ENDED, 0, 0);
}
- (void)hovered:(UIGestureRecognizer *)recognizer {
  int32_t phase = pudu_gesture_phase(recognizer.state);
  if (phase != 0) pudu_gesture_fire(self.tag, PUDU_GESTURE_HOVER, phase, 0, 0);
}
@end

static const char pudu_gesture_key = 0;

/* Replaces a control's Pudu recognizers with those in `mask`. */
static void pudu_gestures_attach(UIView *control, uint32_t tag, uint32_t mask) {
  PuduGestureTarget *target = [PuduGestureTarget new];
  NSMutableArray<UIGestureRecognizer *> *made = [NSMutableArray new];
  for (UIGestureRecognizer *old in objc_getAssociatedObject(control, &pudu_gesture_key)) [control removeGestureRecognizer:old];
  target.tag = tag;
  if (mask & PUDU_GESTURE_PRESS) [made addObject:[[UILongPressGestureRecognizer alloc] initWithTarget:target action:@selector(pressed:)]];
  if (mask & PUDU_GESTURE_PAN) [made addObject:[[UIPanGestureRecognizer alloc] initWithTarget:target action:@selector(panned:)]];
  if (mask & PUDU_GESTURE_PINCH) [made addObject:[[UIPinchGestureRecognizer alloc] initWithTarget:target action:@selector(pinched:)]];
  if (mask & PUDU_GESTURE_ROTATION) [made addObject:[[UIRotationGestureRecognizer alloc] initWithTarget:target action:@selector(rotated:)]];
  if (mask & PUDU_GESTURE_SWIPE) {
    const UISwipeGestureRecognizerDirection directions[] = {
      UISwipeGestureRecognizerDirectionLeft, UISwipeGestureRecognizerDirectionRight,
      UISwipeGestureRecognizerDirectionUp, UISwipeGestureRecognizerDirectionDown,
    };
    for (size_t i = 0; i < sizeof directions / sizeof directions[0]; i++) {
      UISwipeGestureRecognizer *swipe = [[UISwipeGestureRecognizer alloc] initWithTarget:target action:@selector(swiped:)];
      swipe.direction = directions[i];
      [made addObject:swipe];
    }
  }
  if (mask & PUDU_GESTURE_TOUCH) {
    UILongPressGestureRecognizer *touch = [[UILongPressGestureRecognizer alloc] initWithTarget:target action:@selector(touched:)];
    touch.minimumPressDuration = 0.0;
    touch.cancelsTouchesInView = NO;
    [made addObject:touch];
  }
  if (mask & PUDU_GESTURE_DOUBLE_TAP) {
    UITapGestureRecognizer *dt = [[UITapGestureRecognizer alloc] initWithTarget:target action:@selector(doubleTapped:)];
    dt.numberOfTapsRequired = 2;
    [made addObject:dt];
  }
  if (mask & PUDU_GESTURE_HOVER) {
    if (@available(iOS 13.0, *)) {
      UIHoverGestureRecognizer *hv = [[UIHoverGestureRecognizer alloc] initWithTarget:target action:@selector(hovered:)];
      [made addObject:hv];
    }
  }
  for (UIGestureRecognizer *recognizer in made) [control addGestureRecognizer:recognizer];
  control.userInteractionEnabled = control.userInteractionEnabled || made.count > 0;
  /* The target lives as long as its recognizers. */
  objc_setAssociatedObject(control, &pudu_gesture_key, made, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  objc_setAssociatedObject(made, &pudu_gesture_key, target, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static const char pudu_hit_slop_key = 0;

@interface UIView (PuduHitSlop)
@end
@implementation UIView (PuduHitSlop)
- (BOOL)pudu_pointInside:(CGPoint)point withEvent:(UIEvent *)event {
  NSValue *stored = objc_getAssociatedObject(self, &pudu_hit_slop_key);
  if (stored != nil) {
    UIEdgeInsets slop = [stored UIEdgeInsetsValue];
    CGRect expanded = CGRectMake(self.bounds.origin.x - slop.left, self.bounds.origin.y - slop.top,
                                 self.bounds.size.width + slop.left + slop.right,
                                 self.bounds.size.height + slop.top + slop.bottom);
    if (CGRectContainsPoint(expanded, point)) return YES;
  }
  return [self pudu_pointInside:point withEvent:event];
}
@end

static void pudu_hit_slop_set(UIView *view, uint32_t top, uint32_t right, uint32_t bottom, uint32_t left) {
  static dispatch_once_t once;
  dispatch_once(&once, ^{
    Method orig = class_getInstanceMethod(UIView.class, @selector(pointInside:withEvent:));
    Method swiz = class_getInstanceMethod(UIView.class, @selector(pudu_pointInside:withEvent:));
    if (orig != NULL && swiz != NULL) method_exchangeImplementations(orig, swiz);
  });
  if (top == 0 && right == 0 && bottom == 0 && left == 0) {
    objc_setAssociatedObject(view, &pudu_hit_slop_key, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  } else {
    UIEdgeInsets slop = UIEdgeInsetsMake((CGFloat)top, (CGFloat)left, (CGFloat)bottom, (CGFloat)right);
    objc_setAssociatedObject(view, &pudu_hit_slop_key, [NSValue valueWithUIEdgeInsets:slop], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  }
}

#endif
