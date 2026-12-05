#ifndef PUDU_IOS_DEVICE_H
#define PUDU_IOS_DEVICE_H

/* What the device is and how it reaches the network. DEVICE answers once
   with DESCRIBED. NETWORK keeps a path monitor on the main queue that sends
   NETWORKED when watching starts and whenever the kind of link changes.
   AWAKE holds the idle timer off while the application is in front. */
#import <CoreMotion/CoreMotion.h>
#import <Network/Network.h>
#import <UIKit/UIKit.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/utsname.h>
#include "pudu_ios_events.h"
#include "pudu_ios_feedback.h"
#include "pudu_ios_scene.h"
#include "pudu_ios_stream.h"

enum { PUDU_LINK_OFFLINE, PUDU_LINK_WIFI, PUDU_LINK_CELLULAR, PUDU_LINK_WIRED, PUDU_LINK_UNKNOWN };

static nw_path_monitor_t pudu_network_monitor;
static uint32_t pudu_network_link = PUDU_LINK_UNKNOWN;
/* How many NETWORKED events were queued, for the device self-test. */
static unsigned pudu_networked_count;

/* The hardware model: the simulated device's identifier on the simulator,
   where uname names the host processor, else the machine identifier. */
static NSString *pudu_device_model(void) {
  const char *simulated = getenv("SIMULATOR_MODEL_IDENTIFIER");
  if (simulated != NULL) return @(simulated);
  struct utsname names;
  if (uname(&names) != 0) return UIDevice.currentDevice.model;
  return @(names.machine);
}

/* DEVICE: the tag. The language falls back to "en" when the person lists none. */
static void pudu_do_device(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  NSString *language = NSLocale.preferredLanguages.firstObject ?: @"en";
  NSArray *lines = @[ @"ios", UIDevice.currentDevice.systemVersion, pudu_device_model(), language, NSTimeZone.localTimeZone.name ];
  uint32_t scale = (uint32_t)lround([UIFontMetrics.defaultMetrics scaledValueForValue:100]);
  pudu_queue(PUDU_UI_DESCRIBED, tag, [lines componentsJoinedByString:@"\n"], scale);
}

static uint32_t pudu_link_of(nw_path_t path) {
  if (nw_path_get_status(path) != nw_path_status_satisfied) return PUDU_LINK_OFFLINE;
  if (nw_path_uses_interface_type(path, nw_interface_type_wifi)) return PUDU_LINK_WIFI;
  if (nw_path_uses_interface_type(path, nw_interface_type_cellular)) return PUDU_LINK_CELLULAR;
  return PUDU_LINK_WIRED;
}

/* NETWORK: 1 to watch, 0 to stop. Watching again repeats the last known link. */
static void pudu_do_network(pudu_reader *reader) {
  uint32_t watching = pudu_word(reader);
  if (watching > 1) pudu_stream_defect("set network watching to", watching);
  if (watching == 0) {
    if (pudu_network_monitor != nil) nw_path_monitor_cancel(pudu_network_monitor);
    pudu_network_monitor = nil;
    pudu_network_link = PUDU_LINK_UNKNOWN;
    return;
  }
  if (pudu_network_monitor != nil) {
    if (pudu_network_link != PUDU_LINK_UNKNOWN) pudu_queue(PUDU_UI_NETWORKED, 0, nil, pudu_network_link);
    return;
  }
  nw_path_monitor_t monitor = nw_path_monitor_create();
  nw_path_monitor_set_queue(monitor, dispatch_get_main_queue());
  nw_path_monitor_set_update_handler(monitor, ^(nw_path_t path) {
    if (pudu_network_monitor != monitor) return;
    uint32_t link = pudu_link_of(path);
    if (link == pudu_network_link) return;
    pudu_network_link = link;
    pudu_networked_count++;
    pudu_queue(PUDU_UI_NETWORKED, 0, nil, link);
  });
  pudu_network_monitor = monitor;
  nw_path_monitor_start(monitor);
}

/* AWAKE: 1 to keep the screen on, 0 to let it sleep. */
static void pudu_do_awake(pudu_reader *reader) {
  uint32_t on = pudu_word(reader);
  if (on > 1) pudu_stream_defect("set keep-awake to", on);
  UIApplication.sharedApplication.idleTimerDisabled = on == 1;
  if (getenv("PUDU_UI_DEVICE_TEST") != NULL) {
    printf("PUDU_DEVICE awake %s\n", UIApplication.sharedApplication.idleTimerDisabled ? "yes" : "no");
    fflush(stdout);
  }
}

/* How many POWERED events were queued, for the services self-test. */
static unsigned pudu_powered_count;

/* BATTERY: the tag. Monitoring stays on once asked for; the simulator
   reports an unknown level and state. */
static void pudu_do_battery(pudu_reader *reader) {
  uint32_t tag = pudu_word(reader);
  UIDevice *device = UIDevice.currentDevice;
  device.batteryMonitoringEnabled = YES;
  static const uint32_t states[] = { [UIDeviceBatteryStateUnknown] = 0, [UIDeviceBatteryStateUnplugged] = 1,
                                     [UIDeviceBatteryStateCharging] = 2, [UIDeviceBatteryStateFull] = 3 };
  int32_t level = device.batteryLevel < 0 ? -1 : (int32_t)lroundf(device.batteryLevel * 100);
  pudu_powered_count++;
  pudu_queue_words(PUDU_UI_POWERED, tag, nil, states[device.batteryState], @[ @(level) ]);
}

/* BRIGHTNESS: the percent. */
static void pudu_do_brightness(pudu_reader *reader) {
  uint32_t percent = pudu_word(reader);
  if (percent > 100) pudu_stream_defect("set brightness to", percent);
  UIScreen.mainScreen.brightness = (CGFloat)percent / 100;
}

/* ORIENTATION: 0 any, 1 portrait, 2 landscape. The root controller reports
   the mask, and the scene is asked to turn to it at once. */
static void pudu_do_orientation(pudu_reader *reader) {
  static const UIInterfaceOrientationMask masks[] = { UIInterfaceOrientationMaskAll, UIInterfaceOrientationMaskPortrait,
                                                      UIInterfaceOrientationMaskLandscape };
  uint32_t code = pudu_word(reader);
  if (code > 2) pudu_stream_defect("locked unknown orientation", code);
  pudu_orientation_mask = masks[code];
  UIViewController *root = pudu_alert_presenter;
  if (@available(iOS 16.0, *)) {
    [root setNeedsUpdateOfSupportedInterfaceOrientations];
    UIWindowSceneGeometryPreferencesIOS *preferences = [[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:masks[code]];
    [root.view.window.windowScene requestGeometryUpdateWithPreferences:preferences errorHandler:nil];
  } else {
    /* The only way on iOS 15, the minimum; deprecated from iOS 16. */
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    [UIViewController attemptRotationToDeviceOrientation];
#pragma clang diagnostic pop
  }
}

static CMMotionManager *pudu_motion;
static CMAltimeter *pudu_altimeter;
static CMPedometer *pudu_pedometer;

/* SENSE: 1 or 0, then the interval in milliseconds. Acceleration arrives in
   units of standard gravity and is reported in thousandths of it. A device
   without an accelerometer reports nothing. */
static void pudu_do_sense(pudu_reader *reader) {
  uint32_t on = pudu_word(reader), interval = pudu_word(reader);
  if (on > 1) pudu_stream_defect("set motion sensing to", on);
  if (pudu_motion == nil) pudu_motion = [CMMotionManager new];
  [pudu_motion stopAccelerometerUpdates];
  if (on == 0 || !pudu_motion.accelerometerAvailable) return;
  pudu_motion.accelerometerUpdateInterval = (NSTimeInterval)MAX(interval, 10u) / 1000;
  [pudu_motion startAccelerometerUpdatesToQueue:NSOperationQueue.mainQueue withHandler:^(CMAccelerometerData *data, NSError *error) {
    if (data == nil || error != nil) return;
    CMAcceleration a = data.acceleration;
    pudu_queue_words(PUDU_UI_SENSED, 0, nil, 0, @[ @((int32_t)lround(a.x * 1000)), @((int32_t)lround(a.y * 1000)), @((int32_t)lround(a.z * 1000)) ]);
  }];
}

static void pudu_sensor_gyro(uint32_t interval) {
  if (pudu_motion == nil) pudu_motion = [CMMotionManager new];
  [pudu_motion stopGyroUpdates];
  if (interval == 0 || !pudu_motion.gyroAvailable) return;
  pudu_motion.gyroUpdateInterval = (NSTimeInterval)MAX(interval, 10u) / 1000.0;
  [pudu_motion startGyroUpdatesToQueue:NSOperationQueue.mainQueue withHandler:^(CMGyroData *data, NSError *error) {
    if (data == nil || error != nil) return;
    CMRotationRate r = data.rotationRate;
    pudu_queue_words(PUDU_UI_SENSOR_DATA, 1, nil, 0,
                     @[ @((int32_t)lround(r.x * 1000.0)), @((int32_t)lround(r.y * 1000.0)), @((int32_t)lround(r.z * 1000.0)) ]);
  }];
}

static void pudu_sensor_magnetometer(uint32_t interval) {
  if (pudu_motion == nil) pudu_motion = [CMMotionManager new];
  [pudu_motion stopMagnetometerUpdates];
  if (interval == 0 || !pudu_motion.magnetometerAvailable) return;
  pudu_motion.magnetometerUpdateInterval = (NSTimeInterval)MAX(interval, 10u) / 1000.0;
  [pudu_motion startMagnetometerUpdatesToQueue:NSOperationQueue.mainQueue withHandler:^(CMMagnetometerData *data, NSError *error) {
    if (data == nil || error != nil) return;
    CMMagneticField f = data.magneticField;
    pudu_queue_words(PUDU_UI_SENSOR_DATA, 2, nil, 0,
                     @[ @((int32_t)lround(f.x * 1000.0)), @((int32_t)lround(f.y * 1000.0)), @((int32_t)lround(f.z * 1000.0)) ]);
  }];
}

static void pudu_sensor_barometer(uint32_t interval) {
  if (pudu_altimeter != nil) [pudu_altimeter stopRelativeAltitudeUpdates];
  if (interval == 0 || ![CMAltimeter isRelativeAltitudeAvailable]) return;
  if (pudu_altimeter == nil) pudu_altimeter = [CMAltimeter new];
  [pudu_altimeter startRelativeAltitudeUpdatesToQueue:NSOperationQueue.mainQueue withHandler:^(CMAltitudeData *data, NSError *error) {
    if (data == nil || error != nil) return;
    int32_t pa = (int32_t)lround(data.pressure.doubleValue * 1000.0);
    int32_t alt_mm = (int32_t)lround(data.relativeAltitude.doubleValue * 1000.0);
    pudu_queue_words(PUDU_UI_SENSOR_DATA, 3, nil, 0, @[ @(pa), @(alt_mm), @(0) ]);
  }];
}

static void pudu_sensor_pedometer(uint32_t interval) {
  if (pudu_pedometer != nil) [pudu_pedometer stopPedometerUpdates];
  if (interval == 0 || ![CMPedometer isStepCountingAvailable]) return;
  if (pudu_pedometer == nil) pudu_pedometer = [CMPedometer new];
  [pudu_pedometer startPedometerUpdatesFromDate:[NSDate date] withHandler:^(CMPedometerData *data, NSError *error) {
    if (data == nil || error != nil) return;
    int32_t steps = data.numberOfSteps.intValue;
    int32_t dist_mm = data.distance != nil ? (int32_t)lround(data.distance.doubleValue * 1000.0) : 0;
    dispatch_async(dispatch_get_main_queue(), ^{
      pudu_queue_words(PUDU_UI_SENSOR_DATA, 4, nil, 0, @[ @(steps), @(dist_mm), @(0) ]);
    });
  }];
}

/* SENSOR_WATCH: kind (1 gyro, 2 mag, 3 baro, 4 pedometer), intervalMs (0 stops). */
static void pudu_do_sensor_watch(pudu_reader *reader) {
  static void (*const handlers[5])(uint32_t) = {
    [1] = pudu_sensor_gyro,
    [2] = pudu_sensor_magnetometer,
    [3] = pudu_sensor_barometer,
    [4] = pudu_sensor_pedometer,
  };
  uint32_t kind = pudu_word(reader), interval = pudu_word(reader);
  if (kind < 1 || kind > 4) pudu_stream_defect("watched unknown sensor kind", kind);
  handlers[kind](interval);
}

/* The device self-test: once the network monitor has reported, or after ten
   seconds, it stops; the screen then shows the reported link. */
static void pudu_test_device(void (^done)(void)) {
  __block int waited = 0;
  __block void (^check)(void);
  check = ^{
    if (pudu_networked_count == 0 && waited++ < 100) {
      dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 100 * NSEC_PER_MSEC), dispatch_get_main_queue(), check);
      return;
    }
    check = nil;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300 * NSEC_PER_MSEC), dispatch_get_main_queue(), done);
  };
  dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300 * NSEC_PER_MSEC), dispatch_get_main_queue(), check);
}

#endif
