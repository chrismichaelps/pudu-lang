---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_extended.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, system, ui]
aliases: [iOS Extended Header]
---

# iOS Extended Header

## Purpose and interface

Extended native services for iOS: application metadata, screen-capture policy, cellular radio
generation, the system UI root background, the splash overlay, sign in with Apple, and saving to
the photo library.

The header includes the event, feedback, stream and surface headers of the iOS host, and it
imports the platform's authentication, telephony and photo frameworks.

The Android counterpart is [[Android Host]]. Its Apple sign-in entry point reports that the
provider is unavailable, because this header is where the provider lives.

## Grill Log

- **Q:** Why does sign in with Apple exist only in this header? **A:** The provider belongs to iOS; the Android side reports it unavailable so the program takes its browser fallback.
- **Q:** Why does this header include the surface header? **A:** The surface header supplies the color conversion that the root background and overlay use.

## Referenced by

[[iOS Host Adapter]]
