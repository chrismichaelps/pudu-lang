#ifndef PUDU_IOS_COMMERCE_H
#define PUDU_IOS_COMMERCE_H

/* StoreKit in-app purchases, AVAudioSession + AVAudioRecorder, thermal/disk/RAM
   diagnostics, and ongoing progress notifications. */
#import <AVFoundation/AVFoundation.h>
#import <StoreKit/StoreKit.h>
#import <UIKit/UIKit.h>
#import <UserNotifications/UserNotifications.h>
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_stream.h"

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

@interface PuduStoreBridge : NSObject <SKProductsRequestDelegate, SKPaymentTransactionObserver>
@property (nonatomic, assign) uint32_t queryTag;
@property (nonatomic, assign) uint32_t purchaseTag;
@property (strong, nonatomic) NSMutableDictionary<NSString *, SKProduct *> *products;
@property (strong, nonatomic) SKProductsRequest *activeRequest;
@end

@implementation PuduStoreBridge
- (instancetype)init {
  if ((self = [super init])) {
    _products = [NSMutableDictionary dictionary];
    [SKPaymentQueue.defaultQueue addTransactionObserver:self];
  }
  return self;
}
- (void)productsRequest:(SKProductsRequest *)request didReceiveResponse:(SKProductsResponse *)response {
  (void)request;
  NSMutableArray<NSString *> *lines = [NSMutableArray array];
  NSNumberFormatter *fmt = [NSNumberFormatter new];
  fmt.numberStyle = NSNumberFormatterCurrencyStyle;
  for (SKProduct *p in response.products) {
    self.products[p.productIdentifier] = p;
    fmt.locale = p.priceLocale;
    NSString *price = [fmt stringFromNumber:p.price] ?: p.price.stringValue ?: @"";
    [lines addObject:[NSString stringWithFormat:@"%@\t%@\t%@\t%@",
                      p.productIdentifier ?: @"", p.localizedTitle ?: @"", price, p.localizedDescription ?: @""]];
  }
  NSString *payload = [lines componentsJoinedByString:@"\n"];
  uint32_t tag = self.queryTag;
  dispatch_async(dispatch_get_main_queue(), ^{
    pudu_queue(PUDU_UI_IAP_PRODUCTS, tag, payload, 0);
  });
}
- (void)request:(SKRequest *)request didFailWithError:(NSError *)error {
  (void)request;
  (void)error;
  uint32_t tag = self.queryTag;
  dispatch_async(dispatch_get_main_queue(), ^{
    pudu_queue(PUDU_UI_IAP_PRODUCTS, tag, @"", 0);
  });
}
- (void)paymentQueue:(SKPaymentQueue *)queue updatedTransactions:(NSArray<SKPaymentTransaction *> *)transactions {
  for (SKPaymentTransaction *tx in transactions) {
    if (tx.transactionState == SKPaymentTransactionStatePurchased || tx.transactionState == SKPaymentTransactionStateRestored) {
      [queue finishTransaction:tx];
      NSString *pid = tx.payment.productIdentifier ?: @"";
      uint32_t tag = self.purchaseTag;
      dispatch_async(dispatch_get_main_queue(), ^{
        pudu_queue(PUDU_UI_IAP_PURCHASED, tag, pid, 1);
      });
    } else if (tx.transactionState == SKPaymentTransactionStateFailed) {
      [queue finishTransaction:tx];
      uint32_t tag = self.purchaseTag;
      dispatch_async(dispatch_get_main_queue(), ^{
        pudu_queue(PUDU_UI_IAP_PURCHASED, tag, @"", 0);
      });
    }
  }
}
@end

static PuduStoreBridge *pudu_store_bridge;

static PuduStoreBridge *pudu_store_shared(void) {
  if (pudu_store_bridge == nil) pudu_store_bridge = [PuduStoreBridge new];
  return pudu_store_bridge;
}

static void pudu_do_iap_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *joined = pudu_text(reader);
  PuduStoreBridge *bridge = pudu_store_shared();
  bridge.queryTag = tag;
  NSSet<NSString *> *ids = [NSSet setWithArray:[joined componentsSeparatedByString:@"\n"]];
  bridge.activeRequest = [[SKProductsRequest alloc] initWithProductIdentifiers:ids];
  bridge.activeRequest.delegate = bridge;
  [bridge.activeRequest start];
}

static void pudu_do_iap_purchase(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *pid = pudu_text(reader);
  PuduStoreBridge *bridge = pudu_store_shared();
  bridge.purchaseTag = tag;
  SKProduct *product = bridge.products[pid];
  if (product == nil || !SKPaymentQueue.canMakePayments) {
    pudu_queue(PUDU_UI_IAP_PURCHASED, tag, @"", 0);
    return;
  }
  [SKPaymentQueue.defaultQueue addPayment:[SKPayment paymentWithProduct:product]];
}

static void pudu_do_iap_restore(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  PuduStoreBridge *bridge = pudu_store_shared();
  bridge.purchaseTag = tag;
  [SKPaymentQueue.defaultQueue restoreCompletedTransactions];
}

#pragma clang diagnostic pop

/* AUDIO_SESSION: categoryCode (0..3), flags (b0 mixWithOthers, b1 allowBluetooth). */
static void pudu_do_audio_session(pudu_reader *reader) {
  uint32_t cat = pudu_word(reader), flags = pudu_word(reader);
  AVAudioSessionCategory categories[4] = {
    AVAudioSessionCategoryAmbient,
    AVAudioSessionCategoryPlayback,
    AVAudioSessionCategoryRecord,
    AVAudioSessionCategoryPlayAndRecord,
  };
  AVAudioSessionCategory chosen = cat < 4 ? categories[cat] : AVAudioSessionCategoryAmbient;
  AVAudioSessionCategoryOptions opts = 0;
  if ((flags & 1u) != 0) opts |= AVAudioSessionCategoryOptionMixWithOthers;
  if ((flags & 2u) != 0) opts |= AVAudioSessionCategoryOptionAllowBluetoothA2DP;
  [AVAudioSession.sharedInstance setCategory:chosen withOptions:opts error:nil];
  [AVAudioSession.sharedInstance setActive:YES error:nil];
}

static AVAudioRecorder *pudu_audio_recorder;
static NSString *pudu_audio_record_path;

/* AUDIO_RECORD: reported, active (0/1), sampleRate. */
static void pudu_do_audio_record(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), active = pudu_word(reader), hz = pudu_word(reader);
  if (active == 0) {
    NSString *path = pudu_audio_record_path ?: @"";
    BOOL ok = NO;
    if (pudu_audio_recorder != nil) {
      [pudu_audio_recorder stop];
      pudu_audio_recorder = nil;
      ok = path.length > 0 && [NSFileManager.defaultManager fileExistsAtPath:path];
    }
    pudu_audio_record_path = nil;
    pudu_queue(PUDU_UI_AUDIO_RECORDED, tag, ok ? path : @"", ok ? 1 : 0);
    return;
  }
  if (pudu_audio_recorder != nil) {
    [pudu_audio_recorder stop];
    pudu_audio_recorder = nil;
  }
  NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:
      [NSString stringWithFormat:@"pudu-rec-%@.m4a", NSUUID.UUID.UUIDString]];
  NSDictionary *settings = @{
    AVFormatIDKey : @(kAudioFormatMPEG4AAC),
    AVSampleRateKey : @(hz > 0 ? hz : 44100u),
    AVNumberOfChannelsKey : @1,
    AVEncoderAudioQualityKey : @(AVAudioQualityHigh),
  };
  AVAudioRecorder *rec = [[AVAudioRecorder alloc] initWithURL:[NSURL fileURLWithPath:path] settings:settings error:nil];
  if (rec != nil && [rec record]) {
    pudu_audio_recorder = rec;
    pudu_audio_record_path = path;
  } else {
    pudu_queue(PUDU_UI_AUDIO_RECORDED, tag, @"", 0);
  }
}

/* DIAG_QUERY: reported. Delivers thermalCode (0..3) and freeDiskMb\ttotalRamMb. */
static void pudu_do_diag_query(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSProcessInfoThermalState state = NSProcessInfo.processInfo.thermalState;
  uint32_t code = (uint32_t)MIN((NSInteger)state, 3);
  unsigned long long ramMb = NSProcessInfo.processInfo.physicalMemory / (1024ULL * 1024ULL);
  NSDictionary *attrs = [NSFileManager.defaultManager attributesOfFileSystemForPath:NSHomeDirectory() error:nil];
  unsigned long long freeMb = [attrs[NSFileSystemFreeSize] unsignedLongLongValue] / (1024ULL * 1024ULL);
  NSString *payload = [NSString stringWithFormat:@"%llu\t%llu", freeMb, ramMb];
  pudu_queue(PUDU_UI_DIAG_REPORT, tag, payload, code);
}

/* LIVE_PROGRESS: id, progress, maxProgress (0 dismisses), title, body. */
static void pudu_do_live_progress(pudu_reader *reader) {
  uint32_t id = pudu_word(reader), prog = pudu_word(reader), maxProg = pudu_word(reader);
  NSString *title = pudu_text(reader), *body = pudu_text(reader);
  NSString *ident = [NSString stringWithFormat:@"pudu.live.%u", id];
  if (maxProg == 0) {
    [UNUserNotificationCenter.currentNotificationCenter removeDeliveredNotificationsWithIdentifiers:@[ ident ]];
    return;
  }
  UNMutableNotificationContent *content = [UNMutableNotificationContent new];
  content.title = title;
  content.body = [NSString stringWithFormat:@"%@ (%u/%u)", body, prog, maxProg];
  UNNotificationRequest *req = [UNNotificationRequest requestWithIdentifier:ident content:content trigger:nil];
  [UNUserNotificationCenter.currentNotificationCenter addNotificationRequest:req withCompletionHandler:nil];
}

#endif
