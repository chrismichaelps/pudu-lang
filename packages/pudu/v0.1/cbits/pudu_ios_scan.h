#ifndef PUDU_IOS_SCAN_H
#define PUDU_IOS_SCAN_H

/* Camera barcode and QR code scanner using AVFoundation metadata output. */
#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>
#include <stdint.h>
#include "pudu_ios_events.h"
#include "pudu_ios_feedback.h"
#include "pudu_ios_stream.h"

@interface PuduScannerController : UIViewController <AVCaptureMetadataOutputObjectsDelegate>
@property (nonatomic, assign) uint32_t scanTag;
@property (nonatomic, assign) uint32_t formatsMask;
@property (nonatomic, strong) AVCaptureSession *session;
@property (nonatomic, strong) AVCaptureVideoPreviewLayer *preview;
@property (nonatomic, assign) BOOL finished;
@end

@implementation PuduScannerController
- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = UIColor.blackColor;
  AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
  AVCaptureDeviceInput *input = device != nil ? [AVCaptureDeviceInput deviceInputWithDevice:device error:nil] : nil;
  if (input == nil) {
    [self finishWithPayload:@""];
    return;
  }
  AVCaptureSession *session = [AVCaptureSession new];
  if (![session canAddInput:input]) {
    [self finishWithPayload:@""];
    return;
  }
  [session addInput:input];
  AVCaptureMetadataOutput *output = [AVCaptureMetadataOutput new];
  if (![session canAddOutput:output]) {
    [self finishWithPayload:@""];
    return;
  }
  [session addOutput:output];
  [output setMetadataObjectsDelegate:self queue:dispatch_get_main_queue()];
  AVMetadataObjectType types[7] = {
    AVMetadataObjectTypeQRCode,
    AVMetadataObjectTypeEAN13Code,
    AVMetadataObjectTypeEAN8Code,
    AVMetadataObjectTypeCode128Code,
    AVMetadataObjectTypePDF417Code,
    AVMetadataObjectTypeAztecCode,
    AVMetadataObjectTypeDataMatrixCode,
  };
  NSMutableArray<AVMetadataObjectType> *selected = [NSMutableArray array];
  uint32_t mask = self.formatsMask == 0 ? 127u : self.formatsMask;
  NSSet<AVMetadataObjectType> *available = [NSSet setWithArray:output.availableMetadataObjectTypes];
  for (uint32_t bit = 0; bit < 7; bit++) {
    if ((mask & (1u << bit)) != 0 && [available containsObject:types[bit]]) [selected addObject:types[bit]];
  }
  output.metadataObjectTypes = selected;
  AVCaptureVideoPreviewLayer *preview = [AVCaptureVideoPreviewLayer layerWithSession:session];
  preview.videoGravity = AVLayerVideoGravityResizeAspectFill;
  preview.frame = self.view.bounds;
  [self.view.layer addSublayer:preview];
  self.session = session;
  self.preview = preview;
  UIButton *cancel = [UIButton buttonWithType:UIButtonTypeSystem];
  [cancel setTitle:@"Cancel" forState:UIControlStateNormal];
  [cancel setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
  cancel.translatesAutoresizingMaskIntoConstraints = NO;
  [cancel addTarget:self action:@selector(cancelPressed) forControlEvents:UIControlEventTouchUpInside];
  [self.view addSubview:cancel];
  [NSLayoutConstraint activateConstraints:@[
    [cancel.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16],
    [cancel.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-20],
  ]];
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    [session startRunning];
  });
}

- (void)viewDidLayoutSubviews {
  [super viewDidLayoutSubviews];
  self.preview.frame = self.view.bounds;
}

- (void)cancelPressed {
  [self finishWithPayload:@""];
}

- (void)captureOutput:(AVCaptureOutput *)output
    didOutputMetadataObjects:(NSArray<__kindof AVMetadataObject *> *)metadataObjects
              fromConnection:(AVCaptureConnection *)connection {
  (void)output;
  (void)connection;
  if (self.finished) return;
  for (AVMetadataObject *obj in metadataObjects) {
    if ([obj isKindOfClass:AVMetadataMachineReadableCodeObject.class]) {
      NSString *value = ((AVMetadataMachineReadableCodeObject *)obj).stringValue;
      if (value != nil && value.length > 0) {
        [self finishWithPayload:value];
        return;
      }
    }
  }
}

- (void)finishWithPayload:(NSString *)payload {
  if (self.finished) return;
  self.finished = YES;
  [self.session stopRunning];
  uint32_t tag = self.scanTag;
  [self dismissViewControllerAnimated:YES completion:^{
    pudu_queue(PUDU_UI_SCANNED, tag, payload ?: @"", 0);
  }];
}
@end

/* SCAN_CODE: tag, formatsMask. */
static void pudu_do_scan_code(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader), mask = pudu_word(reader);
  if ([AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo] == nil || pudu_alert_presenter == nil) {
    pudu_queue(PUDU_UI_SCANNED, tag, @"", 0);
    return;
  }
  PuduScannerController *controller = [PuduScannerController new];
  controller.scanTag = tag;
  controller.formatsMask = mask;
  controller.modalPresentationStyle = UIModalPresentationFullScreen;
  [pudu_alert_presenter presentViewController:controller animated:YES completion:nil];
}

#endif
