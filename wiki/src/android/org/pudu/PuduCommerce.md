---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduCommerce.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, commerce, audio, diagnostics]
aliases: [Android Commerce Bridge]
---

# Android Commerce Bridge

## Purpose and interface

Native side of four Pudu capabilities on Android: in-app purchase queries, purchases and restores;
an audio session and AAC recording through a media recorder; device diagnostics (thermal state,
free disk space and memory); and ongoing live progress notifications on a dedicated channel.

Each entry point takes a tag that the reply carries back. Replies are sent as numeric event codes:
`IAP_PRODUCTS` (98), `IAP_PURCHASED` (99), `AUDIO_RECORDED` (100) and `DIAG_REPORT` (101). The
class is final and holds only static state, including the active recorder and its output path.

## Refused purchase requests (#1301)

The Android host links no store. The three purchase requests (product query, purchase and restore)
answer `UNAVAILABLE` (111) with reason `Unsupported`, sent through [[PuduRefusal]]. Decoded by
[[Std Mobile Unavailable]].

## Grill Log

- **Q:** Why are replies numeric event codes rather than named callbacks? **A:** The native bridge
  routes each reply by its code and tag, so the Pudu side needs no per-capability listener type.
- **Q:** Why does the recorder keep its path in static state? **A:** A recording started by one
  request is stopped by a later one, so the active recording must outlive the call that began it.

## Referenced by

[[Android Host]]
