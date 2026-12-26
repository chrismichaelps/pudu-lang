#ifndef PUDU_IOS_TOOLS_H
#define PUDU_IOS_TOOLS_H

/* Native image manipulation, video thumbnails, compass heading & geocoding,
   background task scheduling, settings intents, and rich clipboard. */
#import <AVFoundation/AVFoundation.h>
#import <BackgroundTasks/BackgroundTasks.h>
#import <CoreLocation/CoreLocation.h>
#import <UIKit/UIKit.h>
#include <math.h>
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_stream.h"

/* IMAGE_EDIT: reported, width, height, rotateDeg, flags (b0 flipH, b1 flipV, b2 png), quality, path. */
static void pudu_do_image_edit(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), reqW = pudu_word(reader), reqH = pudu_word(reader);
  uint32_t rotDeg = pudu_word(reader), flags = pudu_word(reader), quality = pudu_word(reader);
  NSString *path = pudu_text(reader);
  UIImage *src = [UIImage imageWithContentsOfFile:path];
  if (src == nil) {
    pudu_queue(PUDU_UI_IMAGE_EDITED, tag, @"", 0);
    return;
  }
  CGSize orig = src.size;
  CGFloat w = reqW > 0 ? (CGFloat)reqW : (reqH > 0 && orig.height > 0 ? round(orig.width * ((CGFloat)reqH / orig.height)) : orig.width);
  CGFloat h = reqH > 0 ? (CGFloat)reqH : (reqW > 0 && orig.width > 0 ? round(orig.height * ((CGFloat)reqW / orig.width)) : orig.height);
  if (w < 1) w = 1;
  if (h < 1) h = 1;
  BOOL swap = (rotDeg % 180) == 90;
  CGSize outSize = swap ? CGSizeMake(h, w) : CGSizeMake(w, h);
  UIGraphicsImageRendererFormat *fmt = [UIGraphicsImageRendererFormat defaultFormat];
  fmt.scale = 1.0;
  UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:outSize format:fmt];
  UIImage *edited = [renderer imageWithActions:^(UIGraphicsImageRendererContext *ctx) {
    CGContextRef cg = ctx.CGContext;
    CGContextTranslateCTM(cg, outSize.width / 2.0, outSize.height / 2.0);
    if (rotDeg != 0) CGContextRotateCTM(cg, (CGFloat)rotDeg * (CGFloat)M_PI / 180.0);
    CGContextScaleCTM(cg, (flags & 1u) != 0 ? -1.0 : 1.0, (flags & 2u) != 0 ? -1.0 : 1.0);
    [src drawInRect:CGRectMake(-w / 2.0, -h / 2.0, w, h)];
  }];
  BOOL isPng = (flags & 4u) != 0;
  NSData *data = isPng ? UIImagePNGRepresentation(edited) : UIImageJPEGRepresentation(edited, (CGFloat)MIN(MAX(quality, 1u), 100u) / 100.0);
  NSString *outPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
      [NSString stringWithFormat:@"pudu-edit-%@.%@", NSUUID.UUID.UUIDString, isPng ? @"png" : @"jpg"]];
  BOOL ok = data != nil && [data writeToFile:outPath atomically:YES];
  pudu_queue(PUDU_UI_IMAGE_EDITED, tag, ok ? outPath : @"", ok ? 1 : 0);
}

/* VIDEO_THUMB: reported, timeMs, quality, source. */
static void pudu_do_video_thumb(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), timeMs = pudu_word(reader), quality = pudu_word(reader);
  NSString *source = pudu_text(reader);
  NSURL *url = ([source hasPrefix:@"http://"] || [source hasPrefix:@"https://"])
      ? [NSURL URLWithString:source] : [NSURL fileURLWithPath:source];
  if (url == nil) {
    pudu_queue(PUDU_UI_THUMBNAIL_READY, tag, @"", 0);
    return;
  }
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
    AVAssetImageGenerator *gen = [AVAssetImageGenerator assetImageGeneratorWithAsset:asset];
    gen.appliesPreferredTrackTransform = YES;
    CMTime at = CMTimeMake((int64_t)timeMs, 1000);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    CGImageRef cg = [gen copyCGImageAtTime:at actualTime:NULL error:nil];
#pragma clang diagnostic pop
    NSString *outPath = @"";
    BOOL ok = NO;
    if (cg != NULL) {
      UIImage *img = [UIImage imageWithCGImage:cg];
      CGImageRelease(cg);
      NSData *jpeg = UIImageJPEGRepresentation(img, (CGFloat)MIN(MAX(quality, 1u), 100u) / 100.0);
      outPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
          [NSString stringWithFormat:@"pudu-thumb-%@.jpg", NSUUID.UUID.UUIDString]];
      ok = jpeg != nil && [jpeg writeToFile:outPath atomically:YES];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_THUMBNAIL_READY, tag, ok ? outPath : @"", ok ? 1 : 0);
    });
  });
}

@interface PuduHeadingDelegate : NSObject <CLLocationManagerDelegate>
@end

@implementation PuduHeadingDelegate
- (void)locationManager:(CLLocationManager *)manager didUpdateHeading:(CLHeading *)heading {
  (void)manager;
  int32_t mag = (int32_t)lround(heading.magneticHeading * 1000.0);
  int32_t tru = (int32_t)lround(heading.trueHeading * 1000.0);
  int32_t acc = (int32_t)lround(heading.headingAccuracy * 1000.0);
  pudu_queue_words(PUDU_UI_HEADING, 0, nil, 0, @[ @(mag), @(tru), @(acc) ]);
}
@end

static CLLocationManager *pudu_heading_manager;
static PuduHeadingDelegate *pudu_heading_delegate;

/* WATCH_HEADING: active (0 or 1). */
static void pudu_do_watch_heading(pudu_reader *reader) {
  uint32_t on = pudu_word(reader);
  if (on == 0) {
    [pudu_heading_manager stopUpdatingHeading];
    return;
  }
  if (![CLLocationManager headingAvailable]) return;
  if (pudu_heading_manager == nil) {
    pudu_heading_manager = [CLLocationManager new];
    pudu_heading_delegate = [PuduHeadingDelegate new];
    pudu_heading_manager.delegate = pudu_heading_delegate;
  }
  [pudu_heading_manager startUpdatingHeading];
}

/* GEOCODE: reported, address. */
static void pudu_do_geocode(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *address = pudu_text(reader);
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
  CLGeocoder *coder = [CLGeocoder new];
  [coder geocodeAddressString:address completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *error) {
    CLLocation *loc = (error == nil) ? marks.firstObject.location : nil;
    NSString *payload = loc != nil
        ? [NSString stringWithFormat:@"%ld\t%ld", lround(loc.coordinate.latitude * 1e6), lround(loc.coordinate.longitude * 1e6)]
        : @"";
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_GEOCODED, tag, payload, loc != nil ? 1 : 0);
    });
  }];
#pragma clang diagnostic pop
}

/* REVERSE_GEOCODE: reported, latMicro, lonMicro. */
static void pudu_do_reverse_geocode(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  int32_t lat = (int32_t)pudu_word(reader), lon = (int32_t)pudu_word(reader);
  CLLocation *loc = [[CLLocation alloc] initWithLatitude:(double)lat / 1e6 longitude:(double)lon / 1e6];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
  CLGeocoder *coder = [CLGeocoder new];
  [coder reverseGeocodeLocation:loc completionHandler:^(NSArray<CLPlacemark *> *marks, NSError *error) {
    CLPlacemark *pm = (error == nil) ? marks.firstObject : nil;
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    if (pm.name.length > 0) [parts addObject:pm.name];
    if (pm.locality.length > 0) [parts addObject:pm.locality];
    if (pm.administrativeArea.length > 0) [parts addObject:pm.administrativeArea];
    if (pm.country.length > 0) [parts addObject:pm.country];
    NSString *payload = [parts componentsJoinedByString:@", "];
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_GEOCODED, tag, payload, pm != nil ? 1 : 0);
    });
  }];
#pragma clang diagnostic pop
}

/* BG_TASK: reported, minIntervalSec (0 cancels), flags, taskId. */
static void pudu_do_bg_task(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), interval = pudu_word(reader), flags = pudu_word(reader);
  NSString *taskId = pudu_text(reader);
  (void)flags;
  if (interval == 0) {
    [BGTaskScheduler.sharedScheduler cancelTaskRequestWithIdentifier:taskId];
    return;
  }
  [BGTaskScheduler.sharedScheduler registerForTaskWithIdentifier:taskId usingQueue:nil launchHandler:^(BGTask *task) {
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_BG_TASK_FIRED, tag, taskId, 0);
    });
    [task setTaskCompletedWithSuccess:YES];
  }];
  BGAppRefreshTaskRequest *req = [[BGAppRefreshTaskRequest alloc] initWithIdentifier:taskId];
  req.earliestBeginDate = [NSDate dateWithTimeIntervalSinceNow:(NSTimeInterval)interval];
  NSError *problem = nil;
  if (![BGTaskScheduler.sharedScheduler submitTaskRequest:req error:&problem]) {
    uint32_t reason = problem.code == BGTaskSchedulerErrorCodeUnavailable ? PUDU_REFUSED_UNSUPPORTED
        : problem.code == BGTaskSchedulerErrorCodeNotPermitted ? PUDU_REFUSED_NOT_ALLOWED : PUDU_REFUSED_DECLINED;
    pudu_refuse(@"background-task", tag, taskId, reason);
  }
}

/* LAUNCH_INTENT: reported, targetCode, action, uri. */
static void pudu_do_launch_intent(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), target = pudu_word(reader);
  NSString *action = pudu_text(reader), *uri = pudu_text(reader);
  (void)action;
  NSURL *url = nil;
  if (target == 5) {
    if (@available(iOS 16.0, *)) url = [NSURL URLWithString:UIApplicationOpenNotificationSettingsURLString];
    else url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
  } else if (target >= 1 && target <= 8) {
    url = [NSURL URLWithString:UIApplicationOpenSettingsURLString];
  } else if (uri.length > 0) {
    url = [NSURL URLWithString:uri];
  }
  if (url == nil) {
    pudu_queue(PUDU_UI_INTENT_RESULT, tag, nil, 0);
    return;
  }
  [UIApplication.sharedApplication openURL:url options:@{} completionHandler:^(BOOL ok) {
    pudu_queue(PUDU_UI_INTENT_RESULT, tag, nil, ok ? 1 : 0);
  }];
}

/* CLIP_QUERY: reported, readImage (0 or 1). */
static void pudu_do_clip_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), readImg = pudu_word(reader);
  UIPasteboard *pb = UIPasteboard.generalPasteboard;
  uint32_t flags = (pb.hasStrings ? 1u : 0u) | (pb.hasURLs ? 2u : 0u) | (pb.hasImages ? 4u : 0u);
  NSString *imgPath = @"";
  if (readImg == 1 && pb.hasImages && pb.image != nil) {
    NSData *png = UIImagePNGRepresentation(pb.image);
    NSString *outPath = [NSTemporaryDirectory() stringByAppendingPathComponent:
        [NSString stringWithFormat:@"pudu-clip-%@.png", NSUUID.UUID.UUIDString]];
    if (png != nil && [png writeToFile:outPath atomically:YES]) imgPath = outPath;
  }
  pudu_queue(PUDU_UI_CLIP_STATE, tag, imgPath, flags);
}

/* CLIP_SET_IMAGE: path. */
static void pudu_do_clip_set_image(pudu_reader *reader) {
  NSString *path = pudu_text(reader);
  UIImage *img = [UIImage imageWithContentsOfFile:path];
  if (img != nil) UIPasteboard.generalPasteboard.image = img;
}

#endif
