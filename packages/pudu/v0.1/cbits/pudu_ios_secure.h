#ifndef PUDU_IOS_SECURE_H
#define PUDU_IOS_SECURE_H

/* Native iOS Security.framework Keychain, UIDevice/NSProcessInfo power and
   thermal telemetry, and privacy-preserving PHPickerViewController /
   UIDocumentPickerViewController media picker. */
#import <PhotosUI/PhotosUI.h>
#import <Security/Security.h>
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_feedback.h"
#include "pudu_ios_nodes.h"
#include "pudu_ios_stream.h"

enum {
  PUDU_KEYCHAIN_GET = 0,
  PUDU_KEYCHAIN_SET = 1,
  PUDU_KEYCHAIN_DELETE = 2,
  PUDU_MEDIA_IMAGE = 0,
  PUDU_MEDIA_VIDEO = 1,
  PUDU_MEDIA_DOCUMENT = 2
};

/* KEYCHAIN: tag, op, service, account, secret. Reports PUDU_UI_KEYCHAIN_VALUE (72). */
static void pudu_do_keychain(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t op = pudu_word(reader);
  NSString *service = pudu_text(reader);
  NSString *account = pudu_text(reader);
  NSString *secret = pudu_text(reader);

  NSMutableDictionary *query = [@{
    (__bridge id)kSecClass : (__bridge id)kSecClassGenericPassword,
    (__bridge id)kSecAttrService : service ?: @"org.pudu.app",
    (__bridge id)kSecAttrAccount : account ?: @"default",
  } mutableCopy];

  if (op == PUDU_KEYCHAIN_GET) {
    query[(__bridge id)kSecReturnData] = @YES;
    query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
    CFTypeRef result = NULL;
    OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (status == errSecSuccess && result != NULL) {
      NSData *data = (__bridge_transfer NSData *)result;
      NSString *value = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
      pudu_queue(PUDU_UI_KEYCHAIN_VALUE, tag, value, 1);
    } else {
      pudu_queue(PUDU_UI_KEYCHAIN_VALUE, tag, @"", 0);
    }
    return;
  }

  if (op == PUDU_KEYCHAIN_SET) {
    NSData *payload = [(secret ?: @"") dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *update = @{ (__bridge id)kSecValueData : payload };
    OSStatus status = SecItemUpdate((__bridge CFDictionaryRef)query, (__bridge CFDictionaryRef)update);
    if (status == errSecItemNotFound) {
      query[(__bridge id)kSecValueData] = payload;
      query[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
      status = SecItemAdd((__bridge CFDictionaryRef)query, NULL);
    }
    pudu_queue(PUDU_UI_KEYCHAIN_VALUE, tag, @"", status == errSecSuccess ? 1 : 0);
    return;
  }

  if (op == PUDU_KEYCHAIN_DELETE) {
    OSStatus status = SecItemDelete((__bridge CFDictionaryRef)query);
    BOOL ok = (status == errSecSuccess || status == errSecItemNotFound);
    pudu_queue(PUDU_UI_KEYCHAIN_VALUE, tag, @"", ok ? 1 : 0);
    return;
  }

  pudu_queue(PUDU_UI_KEYCHAIN_VALUE, tag, @"", 0);
}

/* POWER_QUERY: tag. Reports PUDU_UI_POWER_STATE (73) with flags in detail and percent in words[0]. */
static void pudu_do_power_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  UIDevice *dev = UIDevice.currentDevice;
  dev.batteryMonitoringEnabled = YES;
  float level = dev.batteryLevel;
  int32_t percent = level < 0.0f ? -1 : (int32_t)(level * 100.0f + 0.5f);
  BOOL charging = (dev.batteryState == UIDeviceBatteryStateCharging || dev.batteryState == UIDeviceBatteryStateFull);
  NSProcessInfo *proc = NSProcessInfo.processInfo;
  BOOL lowPower = proc.lowPowerModeEnabled;
  uint32_t thermal = 0;
  switch (proc.thermalState) {
    case NSProcessInfoThermalStateNominal: thermal = 0; break;
    case NSProcessInfoThermalStateFair: thermal = 1; break;
    case NSProcessInfoThermalStateSerious: thermal = 2; break;
    case NSProcessInfoThermalStateCritical: thermal = 3; break;
  }
  uint32_t flags = (charging ? 1u : 0u) | (lowPower ? 2u : 0u) | ((thermal & 3u) << 2u);
  pudu_queue_words(PUDU_UI_POWER_STATE, tag, nil, flags, @[ @(percent) ]);
}

@interface PuduMediaDelegate : NSObject <PHPickerViewControllerDelegate, UIDocumentPickerDelegate>
@property (nonatomic, assign) uint32_t tag;
@end

static PuduMediaDelegate *pudu_media_delegate;

@implementation PuduMediaDelegate
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
  uint32_t tag = self.tag;
  [picker dismissViewControllerAnimated:YES completion:nil];
  if (results.count == 0) {
    pudu_queue(PUDU_UI_MEDIA_PICKED, tag, @"", 0);
    pudu_media_delegate = nil;
    return;
  }
  NSString *ident = results.firstObject.assetIdentifier ?: @"picked";
  pudu_queue(PUDU_UI_MEDIA_PICKED, tag, ident, 1);
  pudu_media_delegate = nil;
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
  (void)controller;
  uint32_t tag = self.tag;
  NSString *uri = urls.firstObject.absoluteString ?: @"";
  pudu_queue(PUDU_UI_MEDIA_PICKED, tag, uri, uri.length > 0 ? 1 : 0);
  pudu_media_delegate = nil;
}

- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
  (void)controller;
  pudu_queue(PUDU_UI_MEDIA_PICKED, self.tag, @"", 0);
  pudu_media_delegate = nil;
}
@end

/* MEDIA_PICK: tag, kind. Presents PHPickerViewController or UIDocumentPickerViewController. */
static void pudu_do_media_pick(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  uint32_t kind = pudu_word(reader);
  UIViewController *presenter = pudu_alert_presenter;
  while (presenter.presentedViewController != nil) presenter = presenter.presentedViewController;
  if (presenter == nil) {
    pudu_queue(PUDU_UI_MEDIA_PICKED, tag, @"", 0);
    return;
  }
  pudu_media_delegate = [PuduMediaDelegate new];
  pudu_media_delegate.tag = tag;
  if (kind == PUDU_MEDIA_DOCUMENT) {
    UIDocumentPickerViewController *doc = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[ UTTypeItem ]];
    doc.delegate = pudu_media_delegate;
    [presenter presentViewController:doc animated:YES completion:nil];
    return;
  }
  PHPickerConfiguration *cfg = [[PHPickerConfiguration alloc] initWithPhotoLibrary:PHPhotoLibrary.sharedPhotoLibrary];
  cfg.selectionLimit = 1;
  cfg.filter = (kind == PUDU_MEDIA_VIDEO) ? [PHPickerFilter videosFilter] : [PHPickerFilter imagesFilter];
  PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:cfg];
  picker.delegate = pudu_media_delegate;
  [presenter presentViewController:picker animated:YES completion:nil];
}

#endif
