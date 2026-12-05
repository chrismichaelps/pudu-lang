#ifndef PUDU_IOS_EXTENDED_H
#define PUDU_IOS_EXTENDED_H

/* Extended mobile native services: application metadata, screen-capture policy,
   cellular generation, system UI root background, splash overlay, Sign in with
   Apple, and Photos library save. */
#import <AuthenticationServices/AuthenticationServices.h>
#import <CoreTelephony/CTTelephonyNetworkInfo.h>
#import <Photos/Photos.h>
#import <UIKit/UIKit.h>
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_feedback.h"
#include "pudu_ios_stream.h"
#include "pudu_ios_surface.h"

/* APP_INFO: reported. Delivers bundleId\tversion\tbuild\tname. */
static void pudu_do_app_info(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSBundle *bundle = NSBundle.mainBundle;
  NSDictionary *info = bundle.infoDictionary ?: @{};
  NSString *bundleId = bundle.bundleIdentifier ?: @"";
  NSString *version = info[@"CFBundleShortVersionString"] ?: @"";
  NSString *build = info[@"CFBundleVersion"] ?: @"";
  NSString *name = info[@"CFBundleDisplayName"] ?: info[@"CFBundleName"] ?: @"";
  NSString *payload = [NSString stringWithFormat:@"%@\t%@\t%@\t%@", bundleId, version, build, name];
  pudu_queue(PUDU_UI_APP_INFO_EVENT, tag, payload, 0);
}

static id pudu_screenshot_observer;
static UITextField *pudu_capture_shield;

/* SCREEN_CAPTURE: flags (bit 0 preventCapture, bit 1 observeScreenshots). */
static void pudu_do_screen_capture(pudu_reader *reader) {
  uint32_t flags = pudu_word(reader);
  BOOL prevent = (flags & 1u) != 0;
  BOOL observe = (flags & 2u) != 0;
  UIWindow *window = pudu_alert_presenter.view.window;
  if (prevent && window != nil && pudu_capture_shield == nil) {
    UITextField *field = [[UITextField alloc] initWithFrame:CGRectZero];
    field.secureTextEntry = YES;
    field.userInteractionEnabled = NO;
    [window addSubview:field];
    pudu_capture_shield = field;
  } else if (!prevent && pudu_capture_shield != nil) {
    [pudu_capture_shield removeFromSuperview];
    pudu_capture_shield = nil;
  }
  if (observe && pudu_screenshot_observer == nil) {
    pudu_screenshot_observer = [NSNotificationCenter.defaultCenter
        addObserverForName:UIApplicationUserDidTakeScreenshotNotification
                    object:nil
                     queue:NSOperationQueue.mainQueue
                usingBlock:^(NSNotification *note) {
                  (void)note;
                  pudu_queue(PUDU_UI_SCREENSHOT, 0, nil, 0);
                }];
  } else if (!observe && pudu_screenshot_observer != nil) {
    [NSNotificationCenter.defaultCenter removeObserver:pudu_screenshot_observer];
    pudu_screenshot_observer = nil;
  }
}

static uint32_t pudu_cellular_gen_of(NSString *tech) {
  if (tech == nil) return 0;
  if ([tech isEqualToString:CTRadioAccessTechnologyNR] || [tech isEqualToString:CTRadioAccessTechnologyNRNSA]) return 5;
  if ([tech isEqualToString:CTRadioAccessTechnologyLTE]) return 4;
  if ([tech isEqualToString:CTRadioAccessTechnologyWCDMA] || [tech isEqualToString:CTRadioAccessTechnologyHSDPA] ||
      [tech isEqualToString:CTRadioAccessTechnologyHSUPA] || [tech isEqualToString:CTRadioAccessTechnologyCDMAEVDORev0] ||
      [tech isEqualToString:CTRadioAccessTechnologyCDMAEVDORevA] || [tech isEqualToString:CTRadioAccessTechnologyCDMAEVDORevB] ||
      [tech isEqualToString:CTRadioAccessTechnologyeHRPD]) return 3;
  if ([tech isEqualToString:CTRadioAccessTechnologyGPRS] || [tech isEqualToString:CTRadioAccessTechnologyEdge] ||
      [tech isEqualToString:CTRadioAccessTechnologyCDMA1x]) return 2;
  return 0;
}

/* CELLULAR: reported. Delivers generation code and carrier\tiso. */
static void pudu_do_cellular(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  CTTelephonyNetworkInfo *netInfo = [CTTelephonyNetworkInfo new];
  NSString *tech = netInfo.serviceCurrentRadioAccessTechnology.allValues.firstObject;
  uint32_t gen = pudu_cellular_gen_of(tech);
  pudu_queue(PUDU_UI_CELLULAR_EVENT, tag, @"\t", gen);
}

/* SYSTEM_UI: rootBgRgba, navBarRgba, barStyle. */
static void pudu_do_system_ui(pudu_reader *reader) {
  uint32_t rootBg = pudu_word(reader);
  (void)pudu_word(reader);
  (void)pudu_word(reader);
  if (rootBg != 0) {
    UIColor *color = pudu_rgba_color(rootBg);
    pudu_alert_presenter.view.backgroundColor = color;
    pudu_alert_presenter.view.window.backgroundColor = color;
  }
}

static UIView *pudu_splash_overlay;

/* SPLASH_HIDE: hide (0 hold, 1 hide), fadeMs. */
static void pudu_do_splash_hide(pudu_reader *reader) {
  uint32_t hide = pudu_word(reader), fadeMs = pudu_word(reader);
  UIWindow *window = pudu_alert_presenter.view.window;
  if (hide == 0) {
    if (pudu_splash_overlay == nil && window != nil) {
      UIView *overlay = [[UIView alloc] initWithFrame:window.bounds];
      overlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
      overlay.backgroundColor = window.backgroundColor ?: UIColor.systemBackgroundColor;
      [window addSubview:overlay];
      pudu_splash_overlay = overlay;
    }
    return;
  }
  if (pudu_splash_overlay == nil) return;
  UIView *overlay = pudu_splash_overlay;
  pudu_splash_overlay = nil;
  if (fadeMs == 0) {
    [overlay removeFromSuperview];
  } else {
    [UIView animateWithDuration:(NSTimeInterval)fadeMs / 1000.0
                     animations:^{ overlay.alpha = 0.0; }
                     completion:^(BOOL done) { (void)done; [overlay removeFromSuperview]; }];
  }
}

@interface PuduAppleAuth : NSObject <ASAuthorizationControllerDelegate, ASAuthorizationControllerPresentationContextProviding>
@property (nonatomic, assign) uint32_t tag;
@end

@implementation PuduAppleAuth
- (ASPresentationAnchor)presentationAnchorForAuthorizationController:(ASAuthorizationController *)controller {
  (void)controller;
  return pudu_alert_presenter.view.window ?: [UIWindow new];
}
- (void)authorizationController:(ASAuthorizationController *)controller
   didCompleteWithAuthorization:(ASAuthorization *)authorization {
  (void)controller;
  ASAuthorizationAppleIDCredential *cred = authorization.credential;
  NSString *uid = cred.user ?: @"";
  NSString *idTok = cred.identityToken != nil ? [[NSString alloc] initWithData:cred.identityToken encoding:NSUTF8StringEncoding] : @"";
  NSString *code = cred.authorizationCode != nil ? [[NSString alloc] initWithData:cred.authorizationCode encoding:NSUTF8StringEncoding] : @"";
  NSString *email = cred.email ?: @"";
  NSString *full = cred.fullName != nil ? [NSPersonNameComponentsFormatter localizedStringFromPersonNameComponents:cred.fullName style:NSPersonNameComponentsFormatterStyleDefault options:0] : @"";
  NSString *payload = [NSString stringWithFormat:@"%@\t%@\t%@\t%@\t%@", uid, idTok ?: @"", code ?: @"", email, full ?: @""];
  pudu_queue(PUDU_UI_APPLE_AUTH_EVENT, self.tag, payload, 1);
}
- (void)authorizationController:(ASAuthorizationController *)controller didCompleteWithError:(NSError *)error {
  (void)controller;
  (void)error;
  pudu_queue(PUDU_UI_APPLE_AUTH_EVENT, self.tag, @"", 0);
}
@end

static PuduAppleAuth *pudu_apple_auth;

/* APPLE_AUTH: reported, scopesMask (bit 0 fullName, bit 1 email), nonce. */
static void pudu_do_apple_auth(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), scopes = pudu_word(reader);
  NSString *nonce = pudu_text(reader);
  ASAuthorizationAppleIDProvider *provider = [ASAuthorizationAppleIDProvider new];
  ASAuthorizationAppleIDRequest *request = [provider createRequest];
  NSMutableArray<ASAuthorizationScope> *list = [NSMutableArray array];
  if ((scopes & 1u) != 0) [list addObject:ASAuthorizationScopeFullName];
  if ((scopes & 2u) != 0) [list addObject:ASAuthorizationScopeEmail];
  request.requestedScopes = list;
  if (nonce.length > 0) request.nonce = nonce;
  pudu_apple_auth = [PuduAppleAuth new];
  pudu_apple_auth.tag = tag;
  ASAuthorizationController *controller = [[ASAuthorizationController alloc] initWithAuthorizationRequests:@[ request ]];
  controller.delegate = pudu_apple_auth;
  controller.presentationContextProvider = pudu_apple_auth;
  [controller performRequests];
}

/* SAVE_TO_LIBRARY: reported, kind (1 image, 2 video), path. */
static void pudu_do_save_to_library(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), kind = pudu_word(reader);
  NSString *path = pudu_text(reader);
  NSURL *fileUrl = [NSURL fileURLWithPath:path];
  if (path.length == 0 || ![NSFileManager.defaultManager fileExistsAtPath:path]) {
    pudu_queue(PUDU_UI_SAVED_TO_LIBRARY, tag, nil, 0);
    return;
  }
  [PHPhotoLibrary.sharedPhotoLibrary
      performChanges:^{
        if (kind == 2) [PHAssetChangeRequest creationRequestForAssetFromVideoAtFileURL:fileUrl];
        else [PHAssetChangeRequest creationRequestForAssetFromImageAtFileURL:fileUrl];
      }
   completionHandler:^(BOOL success, NSError *error) {
     (void)error;
     dispatch_async(dispatch_get_main_queue(), ^{
       pudu_queue(PUDU_UI_SAVED_TO_LIBRARY, tag, nil, success ? 1 : 0);
     });
   }];
}

#endif
