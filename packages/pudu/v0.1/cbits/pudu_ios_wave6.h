#ifndef PUDU_IOS_WAVE6_H
#define PUDU_IOS_WAVE6_H

/* Native iOS platform handlers: KeepAwake (194), Contacts CRUD (195..197),
   Calendar CRUD (198..199), Haptics (200), Localization (201), Dynamic Font (202). */
#import <Contacts/Contacts.h>
#import <CoreText/CoreText.h>
#import <EventKit/EventKit.h>
#import <UIKit/UIKit.h>
#include "pudu_ios_events.h"
#include "pudu_ios_stream.h"

static void pudu_do_keep_awake(pudu_reader *reader) {
  BOOL enabled = pudu_word(reader) != 0;
  dispatch_async(dispatch_get_main_queue(), ^{
    [UIApplication sharedApplication].idleTimerDisabled = enabled;
  });
}

static void pudu_do_contacts_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t limit = pudu_word(reader);
  NSString *query = pudu_text(reader);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    CNContactStore *store = [[CNContactStore alloc] init];
    NSArray<id<CNKeyDescriptor>> *keys = @[
      CNContactIdentifierKey, CNContactGivenNameKey, CNContactFamilyNameKey,
      CNContactPhoneNumbersKey, CNContactEmailAddressesKey
    ];
    CNContactFetchRequest *req = [[CNContactFetchRequest alloc] initWithKeysToFetch:keys];
    NSMutableArray<NSString *> *rows = [NSMutableArray array];
    NSString *needle = query.lowercaseString;
    NSError *err = nil;
    [store enumerateContactsWithFetchRequest:req error:&err usingBlock:^(CNContact *contact, BOOL *stop) {
      NSString *full = [[NSString stringWithFormat:@"%@ %@", contact.givenName ?: @"", contact.familyName ?: @""]
        stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
      if (needle.length > 0 && ![full.lowercaseString containsString:needle]) return;
      NSString *phone = contact.phoneNumbers.count > 0 ? (contact.phoneNumbers.firstObject.value.stringValue ?: @"") : @"";
      NSString *email = contact.emailAddresses.count > 0 ? ((NSString *)contact.emailAddresses.firstObject.value ?: @"") : @"";
      [rows addObject:[NSString stringWithFormat:@"%@\t%@\t%@\t%@", contact.identifier ?: @"", full, phone, email]];
      if (limit > 0 && rows.count >= limit) *stop = YES;
    }];
    NSString *payload = [rows componentsJoinedByString:@"\n"];
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_CONTACTS_LIST, tag, payload, 0);
    });
  });
}

static void pudu_do_contacts_add(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *given = pudu_text(reader);
  NSString *family = pudu_text(reader);
  NSString *phone = pudu_text(reader);
  NSString *email = pudu_text(reader);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    CNMutableContact *c = [[CNMutableContact alloc] init];
    c.givenName = given ?: @"";
    c.familyName = family ?: @"";
    if (phone.length > 0) {
      c.phoneNumbers = @[[CNLabeledValue labeledValueWithLabel:CNLabelPhoneNumberMobile value:[CNPhoneNumber phoneNumberWithStringValue:phone]]];
    }
    if (email.length > 0) {
      c.emailAddresses = @[[CNLabeledValue labeledValueWithLabel:CNLabelHome value:email]];
    }
    CNSaveRequest *save = [[CNSaveRequest alloc] init];
    [save addContact:c toContainerWithIdentifier:nil];
    CNContactStore *store = [[CNContactStore alloc] init];
    NSError *err = nil;
    BOOL ok = [store executeSaveRequest:save error:&err];
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_COMPLETED, tag, nil, ok ? 1 : 0);
    });
  });
}

static void pudu_do_contacts_delete(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *contactId = pudu_text(reader);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    CNContactStore *store = [[CNContactStore alloc] init];
    NSError *err = nil;
    CNContact *found = [store unifiedContactWithIdentifier:contactId keysToFetch:@[CNContactIdentifierKey] error:&err];
    BOOL ok = NO;
    if (found != nil) {
      CNMutableContact *mut = [found mutableCopy];
      CNSaveRequest *save = [[CNSaveRequest alloc] init];
      [save deleteContact:mut];
      ok = [store executeSaveRequest:save error:&err];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_COMPLETED, tag, nil, ok ? 1 : 0);
    });
  });
}

static void pudu_do_calendar_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t startSec = pudu_word(reader);
  uint32_t endSec = pudu_word(reader);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    EKEventStore *store = [[EKEventStore alloc] init];
    NSDate *startDate = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)startSec];
    NSDate *endDate = [NSDate dateWithTimeIntervalSince1970:(NSTimeInterval)endSec];
    NSPredicate *pred = [store predicateForEventsWithStartDate:startDate endDate:endDate calendars:nil];
    NSArray<EKEvent *> *events = [store eventsMatchingPredicate:pred];
    NSMutableArray<NSString *> *rows = [NSMutableArray array];
    for (EKEvent *ev in events) {
      long long s = (long long)ev.startDate.timeIntervalSince1970;
      long long e = (long long)ev.endDate.timeIntervalSince1970;
      [rows addObject:[NSString stringWithFormat:@"%@\t%@\t%lld\t%lld\t%@",
        ev.eventIdentifier ?: @"", ev.title ?: @"", s, e, ev.location ?: @""]];
    }
    NSString *payload = [rows componentsJoinedByString:@"\n"];
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_CALENDAR_EVENTS, tag, payload, 0);
    });
  });
}

static void pudu_do_calendar_delete(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *eventId = pudu_text(reader);
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    EKEventStore *store = [[EKEventStore alloc] init];
    EKEvent *ev = [store eventWithIdentifier:eventId];
    BOOL ok = NO;
    if (ev != nil) {
      NSError *err = nil;
      ok = [store removeEvent:ev span:EKSpanThisEvent commit:YES error:&err];
    }
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue(PUDU_UI_COMPLETED, tag, nil, ok ? 1 : 0);
    });
  });
}

static void pudu_do_haptic_play(pudu_reader *reader) {
  uint32_t kind = pudu_word(reader);
  dispatch_async(dispatch_get_main_queue(), ^{
    switch (kind) {
      case 0: {
        UISelectionFeedbackGenerator *g = [[UISelectionFeedbackGenerator alloc] init];
        [g prepare]; [g selectionChanged];
        break;
      }
      case 1: case 2: case 3: case 4: case 5: {
        UIImpactFeedbackStyle s = UIImpactFeedbackStyleMedium;
        if (kind == 1) s = UIImpactFeedbackStyleLight;
        else if (kind == 3) s = UIImpactFeedbackStyleHeavy;
        else if (kind == 4) s = UIImpactFeedbackStyleRigid;
        else if (kind == 5) s = UIImpactFeedbackStyleSoft;
        UIImpactFeedbackGenerator *g = [[UIImpactFeedbackGenerator alloc] initWithStyle:s];
        [g prepare]; [g impactOccurred];
        break;
      }
      case 6: case 7: case 8: {
        UINotificationFeedbackType t = UINotificationFeedbackTypeSuccess;
        if (kind == 7) t = UINotificationFeedbackTypeWarning;
        else if (kind == 8) t = UINotificationFeedbackTypeError;
        UINotificationFeedbackGenerator *g = [[UINotificationFeedbackGenerator alloc] init];
        [g prepare]; [g notificationOccurred:t];
        break;
      }
      default: break;
    }
  });
}

static void pudu_do_locale_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSLocale *loc = [NSLocale currentLocale];
  NSString *lang = loc.localeIdentifier ?: @"en_US";
  NSString *region = [loc objectForKey:NSLocaleCountryCode] ?: @"US";
  NSString *currency = [loc objectForKey:NSLocaleCurrencyCode] ?: @"USD";
  NSString *tz = [NSTimeZone localTimeZone].name ?: @"UTC";
  NSString *fmt = [NSDateFormatter dateFormatFromTemplate:@"j" options:0 locale:loc] ?: @"";
  BOOL is24 = [fmt rangeOfString:@"a"].location == NSNotFound;
  BOOL isMetric = [[loc objectForKey:NSLocaleUsesMetricSystem] boolValue];
  BOOL isRtl = [UIApplication sharedApplication].userInterfaceLayoutDirection == UIUserInterfaceLayoutDirectionRightToLeft;
  uint32_t flags = (is24 ? 1u : 0u) | (isMetric ? 2u : 0u) | (isRtl ? 4u : 0u);
  NSString *payload = [NSString stringWithFormat:@"%@\t%@\t%@\t%@", lang, region, currency, tz];
  pudu_queue(PUDU_UI_LOCALE_INFO, tag, payload, flags);
}

static void pudu_do_font_load(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *family = pudu_text(reader);
  NSString *path = pudu_text(reader);
  NSURL *url = [NSURL fileURLWithPath:path];
  CFErrorRef cfErr = NULL;
  BOOL ok = CTFontManagerRegisterFontsForURL((__bridge CFURLRef)url, kCTFontManagerScopeProcess, &cfErr);
  if (cfErr != NULL) CFRelease(cfErr);
  pudu_queue(PUDU_UI_FONT_LOADED, tag, family ?: @"", ok ? 1 : 0);
}

#endif
