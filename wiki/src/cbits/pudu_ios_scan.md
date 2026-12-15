---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_scan.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, scan, camera]
aliases: [iOS Scan Header]
---

# iOS Scan Header

## Purpose and interface

Barcode and QR code scanner for iOS, built on the camera capture session's metadata output. It
declares a view controller, `PuduScannerController`, which conforms to the metadata output delegate.

The controller holds the tag of the request, the bit mask of formats to recognize, the capture
session and a preview layer. A decoded code is reported as `SCANNED` with the tag and the payload.

The Android counterpart is [[Android Host]], which launches the platform's scanner activity.

## Grill Log

- **Q:** Why does the controller hold the request tag? **A:** The result arrives later, from the delegate, so the tag must be stored with the controller that will report it.
- **Q:** Why a format mask? **A:** A program can ask for only the code types it reads.

## Referenced by

[[iOS Host Adapter]]
