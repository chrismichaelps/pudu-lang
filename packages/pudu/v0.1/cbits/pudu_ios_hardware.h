#ifndef PUDU_IOS_HARDWARE_H
#define PUDU_IOS_HARDWARE_H

/* Camera torch, home-screen quick actions, live speech-to-text, geofencing,
   BLE peripheral scanning, and CoreNFC NDEF tag reading. */
#import <AVFoundation/AVFoundation.h>
#import <CoreBluetooth/CoreBluetooth.h>
#import <CoreLocation/CoreLocation.h>
#import <Speech/Speech.h>
#import <UIKit/UIKit.h>
#include <TargetConditionals.h>
#if !TARGET_OS_SIMULATOR && __has_include(<CoreNFC/CoreNFC.h>)
#import <CoreNFC/CoreNFC.h>
#define PUDU_HAS_CORENFC 1
#else
#define PUDU_HAS_CORENFC 0
#endif
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_stream.h"

/* TORCH: on (0/1), levelPermille (0..1000). */
static void pudu_do_torch(pudu_reader *reader) {
  uint32_t on = pudu_word(reader), level = pudu_word(reader);
  AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
  if (device == nil || !device.hasTorch) {
    if (on != 0) pudu_refuse(@"torch", 0, nil, PUDU_REFUSED_UNSUPPORTED);
    return;
  }
  if (![device lockForConfiguration:nil]) {
    if (on != 0) pudu_refuse(@"torch", 0, nil, PUDU_REFUSED_DECLINED);
    return;
  }
  if (on == 0 || level == 0) {
    device.torchMode = AVCaptureTorchModeOff;
  } else {
    float frac = (float)MIN(level, 1000u) / 1000.0f;
    [device setTorchModeOnWithLevel:MAX(frac, 0.01f) error:nil];
  }
  [device unlockForConfiguration];
}

/* QUICK_ACTIONS: newline-separated id\ttitle\tsubtitle\ticon lines. */
static void pudu_do_quick_actions(pudu_reader *reader) {
  NSString *payload = pudu_text(reader);
  if (payload.length == 0) {
    UIApplication.sharedApplication.shortcutItems = @[];
    return;
  }
  NSMutableArray<UIApplicationShortcutItem *> *items = [NSMutableArray array];
  for (NSString *line in [payload componentsSeparatedByString:@"\n"]) {
    NSArray<NSString *> *parts = [line componentsSeparatedByString:@"\t"];
    if (parts.count < 2 || parts[0].length == 0) continue;
    NSString *subtitle = parts.count >= 3 && parts[2].length > 0 ? parts[2] : nil;
    UIApplicationShortcutIcon *icon = parts.count >= 4 && parts[3].length > 0
        ? [UIApplicationShortcutIcon iconWithSystemImageName:parts[3]] : nil;
    UIApplicationShortcutItem *item = [[UIApplicationShortcutItem alloc] initWithType:parts[0]
                                                                       localizedTitle:parts[1]
                                                                    localizedSubtitle:subtitle
                                                                                 icon:icon
                                                                             userInfo:nil];
    [items addObject:item];
  }
  UIApplication.sharedApplication.shortcutItems = items;
}

static AVAudioEngine *pudu_stt_engine;
static SFSpeechAudioBufferRecognitionRequest *pudu_stt_request;
static SFSpeechRecognitionTask *pudu_stt_task;

static void pudu_stt_stop(void) {
  if (pudu_stt_engine != nil) {
    [pudu_stt_engine stop];
    [pudu_stt_engine.inputNode removeTapOnBus:0];
    pudu_stt_engine = nil;
  }
  [pudu_stt_request endAudio];
  pudu_stt_request = nil;
  [pudu_stt_task cancel];
  pudu_stt_task = nil;
}

/* SPEECH_LISTEN: reported, active (0/1), locale. */
static void pudu_do_speech_listen(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), active = pudu_word(reader);
  NSString *localeId = pudu_text(reader);
  pudu_stt_stop();
  if (active == 0) return;
  NSLocale *loc = localeId.length > 0 ? [NSLocale localeWithLocaleIdentifier:localeId] : NSLocale.currentLocale;
  SFSpeechRecognizer *recognizer = [[SFSpeechRecognizer alloc] initWithLocale:loc];
  if (recognizer == nil || !recognizer.isAvailable) {
    pudu_queue(PUDU_UI_SPEECH_RESULT, tag, @"", 1);
    return;
  }
  AVAudioEngine *engine = [AVAudioEngine new];
  SFSpeechAudioBufferRecognitionRequest *req = [SFSpeechAudioBufferRecognitionRequest new];
  req.shouldReportPartialResults = YES;
  AVAudioFormat *fmt = [engine.inputNode outputFormatForBus:0];
  [engine.inputNode installTapOnBus:0 bufferSize:1024 format:fmt block:^(AVAudioPCMBuffer *buf, AVAudioTime *when) {
    (void)when;
    [req appendAudioPCMBuffer:buf];
  }];
  [engine prepare];
  if (![engine startAndReturnError:nil]) {
    pudu_queue(PUDU_UI_SPEECH_RESULT, tag, @"", 1);
    return;
  }
  pudu_stt_engine = engine;
  pudu_stt_request = req;
  pudu_stt_task = [recognizer recognitionTaskWithRequest:req resultHandler:^(SFSpeechRecognitionResult *res, NSError *err) {
    if (res != nil) {
      NSString *text = res.bestTranscription.formattedString ?: @"";
      BOOL isFinal = res.isFinal;
      dispatch_async(dispatch_get_main_queue(), ^{
        pudu_queue(PUDU_UI_SPEECH_RESULT, tag, text, isFinal ? 1 : 0);
        if (isFinal) pudu_stt_stop();
      });
    } else if (err != nil) {
      dispatch_async(dispatch_get_main_queue(), ^{
        pudu_queue(PUDU_UI_SPEECH_RESULT, tag, @"", 1);
        pudu_stt_stop();
      });
    }
  }];
}

@interface PuduGeofenceDelegate : NSObject <CLLocationManagerDelegate>
@end

@implementation PuduGeofenceDelegate
- (void)locationManager:(CLLocationManager *)manager didEnterRegion:(CLRegion *)region {
  (void)manager;
  pudu_queue(PUDU_UI_GEOFENCE_EVENT, 0, region.identifier ?: @"", 1);
}
- (void)locationManager:(CLLocationManager *)manager didExitRegion:(CLRegion *)region {
  (void)manager;
  pudu_queue(PUDU_UI_GEOFENCE_EVENT, 0, region.identifier ?: @"", 2);
}
- (void)locationManager:(CLLocationManager *)manager monitoringDidFailForRegion:(CLRegion *)region withError:(NSError *)error {
  (void)manager;
  BOOL denied = error.code == kCLErrorDenied || error.code == kCLErrorRegionMonitoringDenied;
  pudu_refuse(@"geofence", 0, region.identifier, denied ? PUDU_REFUSED_NOT_ALLOWED : PUDU_REFUSED_DECLINED);
}
@end

static CLLocationManager *pudu_fence_manager;
static PuduGeofenceDelegate *pudu_fence_delegate;

/* GEOFENCE: latMicro, lonMicro, radiusMeters (0 removes), flags (b0 enter, b1 exit), regionId. */
static void pudu_do_geofence(pudu_reader *reader) {
  int32_t lat = (int32_t)pudu_word(reader), lon = (int32_t)pudu_word(reader);
  uint32_t radius = pudu_word(reader), flags = pudu_word(reader);
  NSString *regionId = pudu_text(reader);
  if (pudu_fence_manager == nil) {
    pudu_fence_manager = [CLLocationManager new];
    pudu_fence_delegate = [PuduGeofenceDelegate new];
    pudu_fence_manager.delegate = pudu_fence_delegate;
  }
  for (CLRegion *existing in pudu_fence_manager.monitoredRegions) {
    if ([existing.identifier isEqualToString:regionId]) {
      [pudu_fence_manager stopMonitoringForRegion:existing];
    }
  }
  if (radius == 0 || regionId.length == 0) return;
  if (![CLLocationManager isMonitoringAvailableForClass:CLCircularRegion.class]) {
    pudu_refuse(@"geofence", 0, regionId, PUDU_REFUSED_UNSUPPORTED);
    return;
  }
  CLAuthorizationStatus allowed = pudu_fence_manager.authorizationStatus;
  if (allowed != kCLAuthorizationStatusAuthorizedAlways && allowed != kCLAuthorizationStatusAuthorizedWhenInUse) {
    pudu_refuse(@"geofence", 0, regionId, PUDU_REFUSED_NOT_ALLOWED);
    return;
  }
  CLLocationCoordinate2D center = CLLocationCoordinate2DMake((double)lat / 1e6, (double)lon / 1e6);
  CLCircularRegion *region = [[CLCircularRegion alloc] initWithCenter:center radius:(CLLocationDistance)radius identifier:regionId];
  region.notifyOnEntry = (flags & 1u) != 0;
  region.notifyOnExit = (flags & 2u) != 0;
  [pudu_fence_manager startMonitoringForRegion:region];
}

@interface PuduBleScanner : NSObject <CBCentralManagerDelegate>
@property (strong, nonatomic) CBCentralManager *central;
@property (strong, nonatomic) NSArray<CBUUID *> *filter;
@property (nonatomic, assign) BOOL wantScan;
- (void)scan;
@end

@implementation PuduBleScanner
/* Starts the wanted scan, or says why it cannot start; a state still being
   found is reported again by the delegate call below. */
- (void)scan {
  if (!self.wantScan) return;
  NSString *service = self.filter.firstObject.UUIDString;
  switch (self.central.state) {
    case CBManagerStatePoweredOn:
      [self.central scanForPeripheralsWithServices:self.filter options:@{ CBCentralManagerScanOptionAllowDuplicatesKey : @NO }];
      break;
    case CBManagerStateUnsupported: pudu_refuse(@"bluetooth", 0, service, PUDU_REFUSED_UNSUPPORTED); break;
    case CBManagerStateUnauthorized: pudu_refuse(@"bluetooth", 0, service, PUDU_REFUSED_NOT_ALLOWED); break;
    case CBManagerStatePoweredOff: pudu_refuse(@"bluetooth", 0, service, PUDU_REFUSED_DECLINED); break;
    default: break;
  }
}
- (void)centralManagerDidUpdateState:(CBCentralManager *)central {
  (void)central;
  [self scan];
}
- (void)centralManager:(CBCentralManager *)central didDiscoverPeripheral:(CBPeripheral *)peripheral
     advertisementData:(NSDictionary<NSString *, id> *)data RSSI:(NSNumber *)rssi {
  (void)central;
  (void)data;
  NSString *payload = [NSString stringWithFormat:@"%@\t%@", peripheral.identifier.UUIDString ?: @"", peripheral.name ?: @""];
  pudu_queue(PUDU_UI_BLE_DEVICE, 0, payload, (uint32_t)rssi.intValue);
}
@end

static PuduBleScanner *pudu_ble_scanner;

/* BLE_SCAN: active (0/1), serviceUuid (empty = all). */
static void pudu_do_ble_scan(pudu_reader *reader) {
  uint32_t active = pudu_word(reader);
  NSString *uuidStr = pudu_text(reader);
  if (active == 0) {
    if (pudu_ble_scanner != nil) {
      pudu_ble_scanner.wantScan = NO;
      [pudu_ble_scanner.central stopScan];
    }
    return;
  }
  NSArray<CBUUID *> *filter = nil;
  if (uuidStr.length > 0) {
    @try {
      filter = @[ [CBUUID UUIDWithString:uuidStr] ];
    } @catch (NSException *malformed) {
      pudu_refuse(@"bluetooth", 0, uuidStr, PUDU_REFUSED_DECLINED);
      return;
    }
  }
  if (pudu_ble_scanner == nil) {
    pudu_ble_scanner = [PuduBleScanner new];
    pudu_ble_scanner.central = [[CBCentralManager alloc] initWithDelegate:pudu_ble_scanner queue:dispatch_get_main_queue()
                                                                  options:@{ CBCentralManagerOptionShowPowerAlertKey : @NO }];
  }
  pudu_ble_scanner.filter = filter;
  pudu_ble_scanner.wantScan = YES;
  [pudu_ble_scanner scan];
}

#if PUDU_HAS_CORENFC
@interface PuduNfcReader : NSObject <NFCNDEFReaderSessionDelegate>
@property (nonatomic, assign) uint32_t tag;
@property (nonatomic, assign) BOOL answered;
@end

@implementation PuduNfcReader
- (void)readerSession:(NFCNDEFReaderSession *)session didDetectNDEFs:(NSArray<NFCNDEFMessage *> *)messages {
  if (self.answered) return;
  self.answered = YES;
  NSMutableString *out = [NSMutableString string];
  for (NFCNDEFMessage *msg in messages) {
    for (NFCNDEFPayload *rec in msg.records) {
      NSString *s = [[NSString alloc] initWithData:rec.payload encoding:NSUTF8StringEncoding];
      if (s.length > 0) {
        if (out.length > 0) [out appendString:@"\n"];
        [out appendString:s];
      }
    }
  }
  [session invalidateSession];
  uint32_t tag = self.tag;
  dispatch_async(dispatch_get_main_queue(), ^{
    pudu_queue(PUDU_UI_NFC_READ, tag, out, 1);
  });
}
- (void)readerSession:(NFCNDEFReaderSession *)session didInvalidateWithError:(NSError *)error {
  (void)session;
  (void)error;
  if (self.answered) return;
  self.answered = YES;
  uint32_t tag = self.tag;
  dispatch_async(dispatch_get_main_queue(), ^{
    pudu_queue(PUDU_UI_NFC_READ, tag, @"", 0);
  });
}
@end

static PuduNfcReader *pudu_nfc_reader;
#endif

/* NFC_SCAN: reported, prompt. */
static void pudu_do_nfc_scan(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *prompt = pudu_text(reader);
#if PUDU_HAS_CORENFC
  if (!NFCNDEFReaderSession.readingAvailable) {
    pudu_queue(PUDU_UI_NFC_READ, tag, @"", 0);
    return;
  }
  pudu_nfc_reader = [PuduNfcReader new];
  pudu_nfc_reader.tag = tag;
  NFCNDEFReaderSession *session = [[NFCNDEFReaderSession alloc] initWithDelegate:pudu_nfc_reader queue:nil invalidateAfterFirstRead:YES];
  if (prompt.length > 0) session.alertMessage = prompt;
  [session beginSession];
#else
  (void)prompt;
  pudu_queue(PUDU_UI_NFC_READ, tag, @"", 0);
#endif
}

#endif
