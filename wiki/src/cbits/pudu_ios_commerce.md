---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_commerce.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, commerce, audio, diagnostics]
aliases: [iOS Commerce Header]
---

# iOS Commerce Header

## Purpose and interface

Native iOS side of in-app purchases, audio session and recording, device diagnostics, and ongoing
progress notifications.

The header covers the platform's purchase framework, the audio session and recorder, thermal,
disk and memory diagnostics, and user notifications. It includes the event and stream headers of
the iOS host and suppresses one deprecation warning for its own section.

The Android counterpart is [[Android Host]], which provides the same four capabilities.

## Grill Log

- **Q:** Why does this header match the Android commerce bridge? **A:** A Pudu program asks for the same capability on either platform and receives the same event codes.
- **Q:** Why is the deprecation warning suppressed? **A:** The header contains a pragma that disables that one warning, so the build stays free of it.

## Referenced by

[[iOS Host Adapter]]
