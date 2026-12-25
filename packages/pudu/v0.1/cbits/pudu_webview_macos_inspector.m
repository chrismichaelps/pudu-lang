/* The page inspector of a view: showing it, closing it, and reporting when a
   person does either. */

#import "pudu_webview_macos.h"

#import <objc/message.h>

/* How often the inspectors are looked at; the platform reports nothing. */
static const NSTimeInterval PUDU_INSPECTOR_INTERVAL = 0.5;

/* Looks allowed before an inspector that was asked for must be visible. */
static const NSInteger PUDU_INSPECTOR_PATIENCE = 20;

/* The inspector docks in the view that holds the page and places itself from
   the bottom, so this view keeps the platform's own origin. */
@implementation PuduWebStage
@end

static NSTimer *pudu_inspector_watch;

static BOOL pudu_inspector_visible(PuduWebView *view) {
  id inspector = [view.webView valueForKey:@"_inspector"];
  SEL visible = NSSelectorFromString(@"isVisible");
  if (inspector == nil || ![inspector respondsToSelector:visible]) {
    return NO;
  }
  return ((BOOL(*)(id, SEL))objc_msgSend)(inspector, visible);
}

static void pudu_inspector_report(PuduWebView *view, BOOL open) {
  view.inspecting = open;
  [[PuduWebHost shared] event:@[ @"devtools", @(view.identifier).stringValue, open ? @"open" : @"closed" ]];
}

static void pudu_inspector_look(PuduWebView *view) {
  BOOL visible = pudu_inspector_visible(view);
  if (visible) {
    view.inspectorPatience = 0;
  } else if (view.inspectorPatience > 0) {
    view.inspectorPatience--;
    return;
  }
  if (visible != view.inspecting) {
    pudu_inspector_report(view, visible);
  }
}

void pudu_webview_watch_inspectors(void) {
  if (pudu_inspector_watch != nil) {
    return;
  }
  pudu_inspector_watch =
      [NSTimer scheduledTimerWithTimeInterval:PUDU_INSPECTOR_INTERVAL
                                      repeats:YES
                                        block:^(NSTimer *timer) {
                                          BOOL watched = NO;
                                          for (PuduWebView *view in [PuduWebHost shared].views.allValues) {
                                            if (view.devtools && view.webView != nil) {
                                              watched = YES;
                                              pudu_inspector_look(view);
                                            }
                                          }
                                          if (!watched) {
                                            [timer invalidate];
                                            pudu_inspector_watch = nil;
                                          }
                                        }];
  pudu_inspector_watch.tolerance = PUDU_INSPECTOR_INTERVAL / 2;
}

int32_t pudu_webview_inspect(PuduWebHost *host, PuduWebView *view, NSString *verb) {
  if (!view.devtools) {
    host.failure = @"developer tools are disabled for this view";
    return PUDU_WEBVIEW_UNSUPPORTED;
  }
  BOOL open = pudu_inspector_visible(view) || view.inspectorPatience > 0;
  if (![verb isEqualToString:@"devtools-state"]) {
    BOOL wanted = [verb isEqualToString:@"devtools-open"] || ([verb isEqualToString:@"devtools-toggle"] && !open);
    id inspector = [view.webView valueForKey:@"_inspector"];
    SEL action = NSSelectorFromString(wanted ? @"show" : @"close");
    if (inspector == nil || ![inspector respondsToSelector:action]) {
      host.failure = @"the inspector cannot be opened programmatically";
      return PUDU_WEBVIEW_UNSUPPORTED;
    }
    ((void (*)(id, SEL))objc_msgSend)(inspector, action);
    view.inspectorPatience = wanted ? PUDU_INSPECTOR_PATIENCE : 0;
    open = wanted;
  }
  pudu_inspector_report(view, open);
  return PUDU_WEBVIEW_DONE;
}
