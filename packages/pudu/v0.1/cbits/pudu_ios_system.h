#ifndef PUDU_IOS_SYSTEM_H
#define PUDU_IOS_SYSTEM_H

/* What the program asks of the system rather than of a control: opening a
   URL in the app that handles it or only in an app that claims it, the share sheet, the clipboard and the
   status bar. Each request that has an outcome reports it once: OPENED
   whether an app opened the URL, SHARED whether the person shared, PASTED the
   clipboard's text. */
#import <AudioToolbox/AudioToolbox.h>
#import <UIKit/UIKit.h>
#include <stdint.h>
#include <stdio.h>
#include "pudu_ios_events.h"
#include "pudu_ios_feedback.h"
#include "pudu_ios_nodes.h"
#include "pudu_ios_scene.h"
#include "pudu_ios_stream.h"

enum { PUDU_STATUS_STYLES = 3 };

/* The share sheet on screen, kept so the self-test can close it. */
static UIActivityViewController *pudu_sharing;

/* OPEN: the tag, then the URL. A URL the platform cannot read reports false. */
static void pudu_do_open(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSURL *url = [NSURL URLWithString:pudu_text(reader)];
  if (url == nil || url.scheme == nil) {
    pudu_queue(PUDU_UI_OPENED, tag, nil, 0);
    return;
  }
  [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL opened) {
    pudu_queue(PUDU_UI_OPENED, tag, nil, opened ? 1 : 0);
  }];
}

/* FOLLOW: the tag, then the URL, opened only as a universal link claimed by an
   installed app; OPENED is false when no app claims it. */
static void pudu_do_follow(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSURL *url = [NSURL URLWithString:pudu_text(reader)];
  if (url == nil || url.scheme == nil) {
    pudu_queue(PUDU_UI_OPENED, tag, nil, 0);
    return;
  }
  [UIApplication.sharedApplication openURL:url
                                   options:@{UIApplicationOpenURLOptionUniversalLinksOnly : @YES}
                         completionHandler:^(BOOL opened) {
                           pudu_queue(PUDU_UI_OPENED, tag, nil, opened ? 1 : 0);
                         }];
}

/* SHARE: the tag, then the text; the sheet anchors to the screen's center on
   an iPad, where it is a popover. */
static void pudu_do_share(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *text = pudu_text(reader);
  UIViewController *presenter = pudu_alert_presenter;
  while (presenter.presentedViewController != nil) presenter = presenter.presentedViewController;
  UIActivityViewController *sheet = [[UIActivityViewController alloc] initWithActivityItems:@[ text ] applicationActivities:nil];
  sheet.completionWithItemsHandler = ^(UIActivityType type, BOOL completed, NSArray *items, NSError *error) {
    (void)type;
    (void)items;
    (void)error;
    if (pudu_sharing == sheet) pudu_sharing = nil;
    pudu_queue(PUDU_UI_SHARED, tag, nil, completed ? 1 : 0);
  };
  sheet.popoverPresentationController.sourceView = presenter.view;
  sheet.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(presenter.view.bounds), CGRectGetMidY(presenter.view.bounds), 1, 1);
  pudu_sharing = sheet;
  [presenter presentViewController:sheet animated:YES completion:nil];
}

/* The latest KEEP text, saved with the application's restorable state, and
   the text decoded at launch, reported once as RESTORED. */
static NSString *pudu_kept;
static NSString *pudu_restored;

static void pudu_do_keep(pudu_reader *reader) { pudu_kept = pudu_text(reader); }

/* IMMERSIVE: 1 or 0. The root controller answers for the status bar, the home
   indicator and the deferred edges, so it is asked to update all three. */
static void pudu_do_immersive(pudu_reader *reader) {
  uint32_t on = pudu_word(reader);
  if (on > 1) pudu_stream_defect("set immersive to", on);
  pudu_immersive = on == 1;
  UIViewController *root = pudu_alert_presenter.view.window.rootViewController;
  [root setNeedsStatusBarAppearanceUpdate];
  [root setNeedsUpdateOfHomeIndicatorAutoHidden];
  [root setNeedsUpdateOfScreenEdgesDeferringSystemGestures];
}

static void pudu_do_copy(pudu_reader *reader) { UIPasteboard.generalPasteboard.string = pudu_text(reader); }

static void pudu_do_paste(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  pudu_queue(PUDU_UI_PASTED, tag, UIPasteboard.generalPasteboard.string ?: @"", 0);
}

/* STATUS: the style code, then 1 to hide the bar or 0 to show it. */
static void pudu_do_status(pudu_reader *reader) {
  static const UIStatusBarStyle styles[PUDU_STATUS_STYLES] = { UIStatusBarStyleDefault, UIStatusBarStyleLightContent, UIStatusBarStyleDarkContent };
  uint32_t style = pudu_word(reader), hidden = pudu_word(reader);
  if (style >= PUDU_STATUS_STYLES) pudu_stream_defect("used unknown status bar style", style);
  if (hidden > 1) pudu_stream_defect("set the status bar hidden to", hidden);
  pudu_status_style = styles[style];
  pudu_status_hidden = hidden == 1;
  [pudu_alert_presenter setNeedsStatusBarAppearanceUpdate];
}

/* VIBRATE: duration in milliseconds (0 cancels; iOS triggers standard system vibrate for > 0). */
static void pudu_do_vibrate(pudu_reader *reader) {
  uint32_t durationMs = pudu_word(reader);
  if (durationMs > 0) AudioServicesPlaySystemSound(kSystemSoundID_Vibrate);
}

/* PRINT_HTML: job name and HTML markup presented through UIPrintInteractionController. */
static void pudu_do_print_html(pudu_reader *reader) {
  NSString *jobName = pudu_text(reader);
  NSString *html = pudu_text(reader);
  if (!UIPrintInteractionController.isPrintingAvailable) return;
  UIPrintInteractionController *printer = UIPrintInteractionController.sharedPrintController;
  UIPrintInfo *info = [UIPrintInfo printInfo];
  info.outputType = UIPrintInfoOutputGeneral;
  info.jobName = jobName.length > 0 ? jobName : @"Document";
  printer.printInfo = info;
  printer.printFormatter = [[UIMarkupTextPrintFormatter alloc] initWithMarkupText:html];
  [printer presentAnimated:YES completionHandler:nil];
}

/* The system self-test: once the share sheet is up it reports it, closes it
   as a person cancelling would, reports the status bar, and stops. */
static void pudu_test_system(void (^done)(void)) {
  __block int waited = 0;
  __block void (^check)(void);
  check = ^{
    if (pudu_sharing == nil || pudu_sharing.presentingViewController == nil) {
      if (waited++ < 50) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 100 * NSEC_PER_MSEC), dispatch_get_main_queue(), check);
        return;
      }
      puts("PUDU_SYSTEM share never shown");
    } else {
      UIActivityViewController *sheet = pudu_sharing;
      puts("PUDU_SYSTEM share shown");
      [sheet dismissViewControllerAnimated:NO completion:nil];
      sheet.completionWithItemsHandler(nil, NO, nil, nil);
    }
    printf("PUDU_SYSTEM status %s %s\n", pudu_status_style == UIStatusBarStyleLightContent ? "light" : "other",
           pudu_status_hidden ? "hidden" : "shown");
    fflush(stdout);
    check = nil;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 500 * NSEC_PER_MSEC), dispatch_get_main_queue(), done);
  };
  check();
}

/* The link self-test: the application opens a URL in its own scheme, which
   the system hands back to it as a link, then stops once that has arrived.
   An https URL stands for a universal link: the system delivers those as a
   browsing activity, so the test hands the delegate that activity. */
static void pudu_test_link(void (^done)(void)) {
  const char *url = getenv("PUDU_UI_LINK_TEST");
  NSURL *link = [NSURL URLWithString:@(url)];
  if ([link.scheme isEqualToString:@"https"]) {
    NSUserActivity *activity = [[NSUserActivity alloc] initWithActivityType:NSUserActivityTypeBrowsingWeb];
    activity.webpageURL = link;
    id<UIApplicationDelegate> delegate = UIApplication.sharedApplication.delegate;
    BOOL continued = [delegate respondsToSelector:@selector(application:continueUserActivity:restorationHandler:)]
      && [delegate application:UIApplication.sharedApplication continueUserActivity:activity
             restorationHandler:^(NSArray<id<UIUserActivityRestoring>> *restoring) { (void)restoring; }];
    printf("PUDU_SYSTEM link %s\n", continued ? "opened" : "refused");
    fflush(stdout);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1500 * NSEC_PER_MSEC), dispatch_get_main_queue(), done);
    return;
  }
  [UIApplication.sharedApplication openURL:[NSURL URLWithString:@(url)] options:@{} completionHandler:^(BOOL opened) {
    printf("PUDU_SYSTEM link %s\n", opened ? "opened" : "refused");
    fflush(stdout);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 1500 * NSEC_PER_MSEC), dispatch_get_main_queue(), done);
  }];
}

#endif
