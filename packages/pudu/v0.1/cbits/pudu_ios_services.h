#ifndef PUDU_IOS_SERVICES_H
#define PUDU_IOS_SERVICES_H

/* Native iOS handlers for detailed network inspection (203), background file
   download/upload (204..205), and EventKit reminders (206..208). */
#import <EventKit/EventKit.h>
#import <Foundation/Foundation.h>
#import <Network/Network.h>
#include <arpa/inet.h>
#include <ifaddrs.h>
#include <net/if.h>
#include "pudu_ios_events.h"
#include "pudu_ios_stream.h"

static NSString *pudu_local_ipv4(BOOL *hasWifi, BOOL *hasCell, BOOL *hasVpn) {
  struct ifaddrs *addrs = NULL;
  NSString *ip = @"";
  if (getifaddrs(&addrs) != 0) return ip;
  for (struct ifaddrs *cur = addrs; cur != NULL; cur = cur->ifa_next) {
    if (cur->ifa_addr == NULL || !(cur->ifa_flags & IFF_UP)) continue;
    NSString *name = [NSString stringWithUTF8String:cur->ifa_name];
    if ([name hasPrefix:@"utun"] || [name hasPrefix:@"ipsec"]) *hasVpn = YES;
    if (cur->ifa_addr->sa_family != AF_INET) continue;
    char buf[INET_ADDRSTRLEN] = {0};
    struct sockaddr_in *sin = (struct sockaddr_in *)cur->ifa_addr;
    if (inet_ntop(AF_INET, &sin->sin_addr, buf, sizeof(buf)) == NULL) continue;
    if ([name isEqualToString:@"en0"]) {
      *hasWifi = YES;
      ip = [NSString stringWithUTF8String:buf];
    } else if ([name hasPrefix:@"pdp_ip"]) {
      *hasCell = YES;
      if (ip.length == 0) ip = [NSString stringWithUTF8String:buf];
    }
  }
  freeifaddrs(addrs);
  return ip;
}

static void pudu_do_net_details(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  BOOL hasWifi = NO, hasCell = NO, hasVpn = NO;
  NSString *ip = pudu_local_ipv4(&hasWifi, &hasCell, &hasVpn);
  uint32_t transport = hasWifi ? 1u : (hasCell ? 2u : (hasVpn ? 4u : 0u));
  BOOL connected = (hasWifi || hasCell || hasVpn);
  BOOL metered = (!hasWifi && hasCell);
  uint32_t flags = (transport & 7u) | (connected ? 8u : 0u) | (metered ? 16u : 0u) | (hasVpn ? 32u : 0u);
  pudu_queue(PUDU_UI_NET_DETAILS_EVENT, tag, ip, flags);
}

static void pudu_do_download_file(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *urlStr = pudu_text(reader);
  NSString *destPath = pudu_text(reader);
  NSURL *url = [NSURL URLWithString:urlStr];
  if (url == nil) {
    pudu_queue(PUDU_UI_TRANSFER_DONE, tag, @"invalid url", 0);
    return;
  }
  NSURLSessionDownloadTask *task = [[NSURLSession sharedSession] downloadTaskWithURL:url
    completionHandler:^(NSURL *location, NSURLResponse *response, NSError *error) {
      (void)response;
      BOOL ok = NO;
      NSString *msg = destPath ?: @"";
      if (error != nil || location == nil) {
        msg = error.localizedDescription ?: @"download failed";
      } else {
        NSFileManager *fm = [NSFileManager defaultManager];
        NSURL *destUrl = [NSURL fileURLWithPath:destPath];
        [fm removeItemAtURL:destUrl error:nil];
        NSError *mvErr = nil;
        ok = [fm moveItemAtURL:location toURL:destUrl error:&mvErr];
        if (!ok) msg = mvErr.localizedDescription ?: @"move failed";
      }
      dispatch_async(dispatch_get_main_queue(), ^{
        if (ok) pudu_queue(PUDU_UI_TRANSFER_PROGRESS, tag, nil, 100);
        pudu_queue(PUDU_UI_TRANSFER_DONE, tag, msg, ok ? 1 : 0);
      });
    }];
  [task resume];
}

static void pudu_do_upload_file(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *urlStr = pudu_text(reader);
  NSString *srcPath = pudu_text(reader);
  NSString *method = pudu_text(reader);
  NSURL *url = [NSURL URLWithString:urlStr];
  if (url == nil) {
    pudu_queue(PUDU_UI_TRANSFER_DONE, tag, @"invalid url", 0);
    return;
  }
  NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
  req.HTTPMethod = method.length > 0 ? method : @"POST";
  NSURL *fileUrl = [NSURL fileURLWithPath:srcPath];
  NSURLSessionUploadTask *task = [[NSURLSession sharedSession] uploadTaskWithRequest:req fromFile:fileUrl
    completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
      (void)data;
      NSInteger code = [response isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)response).statusCode : 0;
      BOOL ok = (error == nil && code >= 200 && code < 300);
      NSString *msg = ok ? [NSString stringWithFormat:@"%ld", (long)code] : (error.localizedDescription ?: [NSString stringWithFormat:@"HTTP %ld", (long)code]);
      dispatch_async(dispatch_get_main_queue(), ^{
        if (ok) pudu_queue(PUDU_UI_TRANSFER_PROGRESS, tag, nil, 100);
        pudu_queue(PUDU_UI_TRANSFER_DONE, tag, msg, ok ? 1 : 0);
      });
    }];
  [task resume];
}

static void pudu_do_reminders_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  BOOL includeCompleted = pudu_word(reader) != 0;
  EKEventStore *store = [[EKEventStore alloc] init];
  NSPredicate *pred = [store predicateForRemindersInCalendars:nil];
  [store fetchRemindersMatchingPredicate:pred completion:^(NSArray<EKReminder *> *reminders) {
    NSMutableArray<NSString *> *rows = [NSMutableArray array];
    for (EKReminder *r in reminders) {
      if (!includeCompleted && r.completed) continue;
      long long due = 0;
      if (r.dueDateComponents != nil) {
        NSDate *d = [[NSCalendar currentCalendar] dateFromComponents:r.dueDateComponents];
        if (d != nil) due = (long long)d.timeIntervalSince1970;
      }
      [rows addObject:[NSString stringWithFormat:@"%@\t%@\t%@\t%d\t%lld",
        r.calendarItemIdentifier ?: @"", r.title ?: @"", r.notes ?: @"", r.completed ? 1 : 0, due]];
    }
    NSString *payload = [rows componentsJoinedByString:@"\n"];
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_REMINDERS_LIST, tag, payload, 0);
    });
  }];
}

static void pudu_do_reminders_add(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t dueSec = pudu_word(reader);
  NSString *title = pudu_text(reader);
  NSString *notes = pudu_text(reader);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    EKEventStore *store = [[EKEventStore alloc] init];
    EKReminder *r = [EKReminder reminderWithEventStore:store];
    r.title = title ?: @"";
    r.notes = notes ?: @"";
    r.calendar = [store defaultCalendarForNewReminders];
    if (dueSec > 0) {
      NSDate *d = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)dueSec];
      r.dueDateComponents = [[NSCalendar currentCalendar]
        components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay | NSCalendarUnitHour | NSCalendarUnitMinute) fromDate:d];
    }
    NSError *err = nil;
    BOOL ok = (r.calendar != nil) && [store saveReminder:r commit:YES error:&err];
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_COMPLETED, tag, nil, ok ? 1 : 0);
    });
  });
}

static void pudu_do_reminders_complete(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  BOOL completed = pudu_word(reader) != 0;
  NSString *rid = pudu_text(reader);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    EKEventStore *store = [[EKEventStore alloc] init];
    EKCalendarItem *item = [store calendarItemWithIdentifier:rid];
    BOOL ok = NO;
    if ([item isKindOfClass:[EKReminder class]]) {
      EKReminder *r = (EKReminder *)item;
      r.completed = completed;
      NSError *err = nil;
      ok = [store saveReminder:r commit:YES error:&err];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_COMPLETED, tag, nil, ok ? 1 : 0);
    });
  });
}

#endif
