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

## Grill Log

- **Q:** Why is the NFC reader conditional on the build target? **A:** The framework is absent in the simulator, and the macro lets one header serve both builds.

## Referenced by

[[iOS Host Adapter]]
