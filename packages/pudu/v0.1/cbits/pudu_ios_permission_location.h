#ifndef PUDU_IOS_PERMISSION_LOCATION_H
#define PUDU_IOS_PERMISSION_LOCATION_H

/* The Location and Location Always permission kinds. pudu_ios_permission.h
   includes this after the shared kind and state codes and the answer type,
   and before its table of kinds. A fresh location manager's status is read
   only after its first authorization report, and a request waiting on the
   prompt is answered by the delegate or by the status leaving
   not-determined, whichever comes first. */
#import <UIKit/UIKit.h>
#include <stdint.h>

#if PUDU_PERMISSION_LOCATION || PUDU_PERMISSION_LOCATION_ALWAYS
/* The location manager's delegate answers the request waiting on it. An
   upgrade to always that the person declines changes nothing, so it also
   ends when the application becomes active again after the prompt. */
@interface PuduLocation : NSObject <CLLocationManagerDelegate>
@property (strong, nonatomic) CLLocationManager *manager;
@property (copy, nonatomic) void (^waiting)(void);
/* Whether the manager has reported its first authorization; until then its
   status can read not-determined for a decision already made. */
@property (nonatomic) BOOL settled;
@property (strong, nonatomic) NSMutableArray<void (^)(void)> *unsettled;
@end
@implementation PuduLocation
- (void)settle {
  if (self.settled) return;
  self.settled = YES;
  NSArray<void (^)(void)> *ready = [self.unsettled copy];
  [self.unsettled removeAllObjects];
  for (void (^then)(void) in ready) then();
}
- (void)locationManagerDidChangeAuthorization:(CLLocationManager *)manager {
  (void)manager;
  [self settle];
  void (^waiting)(void) = self.waiting;
  self.waiting = nil;
  if (waiting != nil) waiting();
}
@end
static PuduLocation *pudu_location;
/* Whether always was asked for once; iOS never asks again after that. */
static NSString *const pudu_always_asked = @"org.pudu.permission.always-asked";

static CLLocationManager *pudu_location_manager(void) {
  if (pudu_location == nil) {
    pudu_location = [PuduLocation new];
    pudu_location.manager = [CLLocationManager new];
    pudu_location.unsettled = [NSMutableArray new];
    pudu_location.manager.delegate = pudu_location;
  }
  return pudu_location.manager;
}
/* Runs `then` once the manager's status can be trusted: after its first
   authorization report, or half a second after it was made. */
static void pudu_location_when_settled(void (^then)(void)) {
  pudu_location_manager();
  if (pudu_location.settled) {
    then();
    return;
  }
  [pudu_location.unsettled addObject:[then copy]];
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 500 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{ [pudu_location settle]; });
}
static uint32_t pudu_location_state(BOOL always) {
  CLLocationManager *manager = pudu_location_manager();
  CLAuthorizationStatus raw = manager.authorizationStatus;
  if (raw == kCLAuthorizationStatusNotDetermined) return PUDU_NOT_ASKED;
  if (raw == kCLAuthorizationStatusRestricted) return PUDU_UNAVAILABLE;
  if (raw == kCLAuthorizationStatusDenied) return PUDU_BLOCKED;
  if (always && raw == kCLAuthorizationStatusAuthorizedWhenInUse) {
    return [NSUserDefaults.standardUserDefaults boolForKey:pudu_always_asked] ? PUDU_BLOCKED : PUDU_DENIED;
  }
  return manager.accuracyAuthorization == CLAccuracyAuthorizationReducedAccuracy ? PUDU_LIMITED : PUDU_GRANTED;
}
/* Answers the request that installed `watched` once the status leaves
   not-determined, checking every tenth of a second for ten seconds. A grant
   the location service loads after the request is made is never reported as
   a change, so the delegate alone can wait for good. Past ten seconds the
   prompt is still on screen and the delegate answers when the person does. */
static void pudu_location_settle(void (^watched)(void), int tries) {
  if (pudu_location.waiting != watched || tries >= 100) return;
  if (pudu_location_state(NO) != PUDU_NOT_ASKED) {
    pudu_location.waiting = nil;
    watched();
    return;
  }
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 100 * NSEC_PER_MSEC), dispatch_get_main_queue(),
                 ^{ pudu_location_settle(watched, tries + 1); });
}
/* Asks for while-using access and installs `then` as the waiting answer. */
static void pudu_location_ask_in_use(void (^then)(void)) {
  pudu_location_manager();
  pudu_location.waiting = then;
  [pudu_location.manager requestWhenInUseAuthorization];
  pudu_location_settle(pudu_location.waiting, 0);
}
#endif
#if PUDU_PERMISSION_LOCATION
static void pudu_location_status(pudu_answer answer) {
  pudu_location_when_settled(^{ answer(pudu_location_state(NO)); });
}
static void pudu_location_request(pudu_answer answer) {
  pudu_location_when_settled(^{
    if (pudu_location_state(NO) != PUDU_NOT_ASKED) {
      answer(pudu_location_state(NO));
      return;
    }
    pudu_location_ask_in_use(^{ answer(pudu_location_state(NO)); });
  });
}
#endif
#if PUDU_PERMISSION_LOCATION_ALWAYS
static void pudu_location_always_status(pudu_answer answer) {
  pudu_location_when_settled(^{ answer(pudu_location_state(YES)); });
}
/* Always is asked in two steps: while using first, then the upgrade. */
static void pudu_location_always_request(pudu_answer answer) {
  if (!pudu_location.settled) {
    pudu_location_when_settled(^{ pudu_location_always_request(answer); });
    return;
  }
  CLLocationManager *manager = pudu_location_manager();
  uint32_t state = pudu_location_state(YES);
  if (state != PUDU_NOT_ASKED && state != PUDU_DENIED) {
    answer(state);
    return;
  }
  if (manager.authorizationStatus == kCLAuthorizationStatusNotDetermined) {
    pudu_location_ask_in_use(^{ pudu_location_always_request(answer); });
    return;
  }
  [NSUserDefaults.standardUserDefaults setBool:YES forKey:pudu_always_asked];
  __block id observer = nil;
  void (^finish)(void) = ^{
    if (observer != nil) [NSNotificationCenter.defaultCenter removeObserver:observer];
    observer = nil;
    pudu_location.waiting = nil;
    answer(pudu_location_state(YES));
  };
  pudu_location.waiting = finish;
  observer = [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidBecomeActiveNotification object:nil
                                                              queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note) {
    (void)note;
    if (pudu_location.waiting == finish) finish();
  }];
  [manager requestAlwaysAuthorization];
}
#endif

#endif
