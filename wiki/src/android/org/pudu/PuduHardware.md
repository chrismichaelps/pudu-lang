---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduHardware.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, hardware, nfc, bluetooth, speech]
aliases: [Android Hardware Bridge]
---

# Android Hardware Bridge

## Purpose and interface

Native side of device hardware for a Pudu Android app: the camera torch with a brightness level,
dynamic launcher shortcuts, live speech-to-text, a Bluetooth Low Energy scanner,
and an NFC reader for NDEF records.

Replies use these event codes: `QUICK_ACTION` (93) and `SPEECH_RESULT` (94). Geofence regions moved
to [[PuduFence]] (#1301). A Bluetooth or torch request this device cannot serve answers
`UNAVAILABLE` (111) through [[PuduRefusal]].
Speech results and errors both arrive as `SPEECH_RESULT`; an error is sent with a status of 1 and
an empty text. The recognizer and the BLE scan callback are held in static fields so that a later
request can stop them.

## Grill Log

- **Q:** Why does a recognition error reuse the result event? **A:** An error is sent on `SPEECH_RESULT` with empty text, so the Pudu side decodes one event type for both outcomes.
- **Q:** Why hold the BLE callback in static state? **A:** A scan started by one request is stopped by another, so the callback must outlive the call that started it.

## Referenced by

[[Android Host]]
