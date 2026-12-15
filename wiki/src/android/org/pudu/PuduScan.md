---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduScan.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, scan, camera]
aliases: [Android Scan Bridge]
---

# Android Scan Bridge

## Purpose and interface

Bridge to the barcode and QR code scanner on Android. `scan(tag, formatsMask)` starts the scanner
for the formats selected by the mask. The scanner's result returns through `onActivityResult`,
which matches the request code `REQUEST_SCAN` (4729).

Each scan reports `SCANNED` (79) with the tag and the decoded payload, or with an empty payload if
the scan produced nothing.

## Grill Log

- **Q:** Why does a scan that cannot start still produce an event? **A:** When no activity is available, or no scanner activity resolves, the scan reports `SCANNED` at once with an empty payload, so the Pudu side's wait on the tag always ends.
- **Q:** When is the QR-only mode requested? **A:** Only when the formats mask is exactly 1.

## Referenced by

[[Android Host]]
