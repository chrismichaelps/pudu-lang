---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_hardware.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, hardware, nfc, bluetooth, speech]
aliases: [iOS Hardware Header]
---

# iOS Hardware Header

## Purpose and interface

Native iOS side of device hardware: the camera torch, home-screen quick actions, live
speech-to-text, geofencing, Bluetooth Low Energy peripheral scanning, and NFC tag reading.

The NFC reader is compiled only where the NFC framework is present and the build is not for the
simulator. Elsewhere the header defines the macro `PUDU_HAS_CORENFC` as 0, so the NFC code is left
out and the rest of the header still builds.

The Android counterpart is [[Android Host]], which provides the same capabilities. Its NFC reader
reads the same NDEF records.

## Refusals

Torch, geofence and Bluetooth answer a request the system cannot serve with `pudu_refuse`
(see [[pudu-ios-events]]). Each refusal is queued with tag 0.

- Torch: a request to turn the light on answers `unsupported` when the device has no torch, and
  `declined` when the device cannot be locked for configuration because another use holds it.
  A request to turn the light off answers nothing.
- Geofence: `unsupported` when region monitoring is not available for circular regions;
  `not allowed` when the location permission is neither always nor when-in-use. A failure the
  system reports while monitoring a region answers `not allowed` when the error is a denial, and
  `declined` otherwise. The region's identifier is the subject.
- Bluetooth: `unsupported` when the radio is unsupported and `not allowed` when the app is not
  authorized. A powered-off radio answers `declined`. A service identifier that does not parse
  answers `declined` and the program keeps running; the scan does not start. The service
  identifier is the subject.

## Grill Log

- **Q:** Why is the NFC reader conditional on the build target? **A:** The framework is absent in the simulator, and the macro lets one header serve both builds.
- **Q:** Why does an off request for the torch answer nothing? **A:** Resolved 2026-12-24. A light that is already off has the result the program asked for, so only a request to turn it on is refused.
- **Q:** Why does a malformed Bluetooth service identifier decline rather than stop the program? **A:** Resolved 2026-12-24. The identifier comes from the program, so the host answers that one request and keeps the rest of the program running.

## Referenced by

[[iOS Host Adapter]]
