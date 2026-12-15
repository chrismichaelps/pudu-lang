---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_platform.h"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Backend]]"
grammar: "grammar/c"
tags: [module, cbits, ios, platform, networking, biometrics]
aliases: [iOS Host Platform]
---

# iOS Host Platform

## Purpose and interface

Header-only Objective-C module included by `pudu_ios_host.m` implementing the `#1067` platform services:
- Keyboard frame observer (`UIKeyboardWillChangeFrameNotification`) emitting `PUDU_UI_KEYBOARD` (`65`)
- Network reachability (`NWPathMonitor`, `-framework Network`) for `NET_QUERY` (`136`) → `PUDU_UI_NET_STATE` (`66`)
- Native WebSocket pool (`NSURLSessionWebSocketTask`) for `WS_OPEN`/`WS_SEND`/`WS_CLOSE` (`137..139`) → `PUDU_UI_WS_EVENT` (`67`)
- Biometric auth (`LAContext`, `-framework LocalAuthentication`) for `BIOMETRIC` (`140`) → `PUDU_UI_BIOMETRIC_RESULT` (`68`)
- Local notifications (`UNUserNotificationCenter`, `-framework UserNotifications`) for `NOTIFY` (`141`) → `PUDU_UI_NOTIFY_RESULT` (`69`)
- Screen wake-lock & brightness (`idleTimerDisabled`, `UIScreen.mainScreen.brightness`) for `SCREEN_CFG` (`142`)
- Native blur/vibrancy (`UIVisualEffectView`) for `BLUR` (`143`)
- Unified permissions status (`PERM_QUERY = 144` → `PUDU_UI_PERM_STATE = 71`)
## Algorithm and invariants

- All UIKit and event-queue callbacks dispatch safely onto the main thread (`dispatch_async(dispatch_get_main_queue(), ...)`).
- WebSocket tasks are tracked by caller-supplied `tag` in a bounded dictionary; closing or error removes the task and emits a terminal `WS_EVENT`.
- Compiles cleanly under `-fobjc-arc -Wall -Wextra -Werror`.

## Grill Log

- **Q:** Why use `NWPathMonitor` instead of `SCNetworkReachability`? **A:** `NWPathMonitor` is the modern Apple Network framework API with direct Wi-Fi, cellular, and constrained-path flags and no deprecated SystemConfiguration warnings.
- **Q:** Why does incoming-link handling stay out of the platform layer? **A:** A single incoming-link event lets the platform layer stay out of link handling, so the program sees the same event whichever path delivered the link.

## Referenced by

[[iOS Host Adapter]] · [[Std Mobile Platform]] · [[Backend Toolchain App]]

## Incoming links (#978)

The deep link forwarding listed above (`URL_OPENED = 70`) is retired. Kind 70 is no longer sent, and kind 70 is not reused. Incoming links are queued as LINKED (30) by [[iOS Host Adapter]], which covers custom schemes, the launching link and universal links.

