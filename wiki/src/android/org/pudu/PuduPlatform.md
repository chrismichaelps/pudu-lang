---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduPlatform.java"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Backend]]"
grammar: "[[grammar/java]]"
tags: [module, android, platform, networking, biometrics]
aliases: [Android Host Platform]
---

# Android Host Platform

## Purpose and interface

Android platform service module invoked from `PuduBridge.java` implementing full parity with `pudu_ios_platform.h`:
- Keyboard inset observer (`ViewTreeObserver.OnGlobalLayoutListener`) emitting event `65`
- Network reachability (`ConnectivityManager` + `NetworkCapabilities`) for `NET_QUERY` (`136`) → event `66`
- Zero-dependency RFC 6455 WebSocket client (`Socket` / `SSLSocket`) for `WS_OPEN`/`WS_SEND`/`WS_CLOSE` (`137..139`) → event `67`
- Biometric availability check & callback for `BIOMETRIC` (`140`) → event `68`
- Local notifications (`NotificationManager` / `NotificationChannel`) for `NOTIFY` (`141`) → event `69`
- Screen wake-lock & brightness (`FLAG_KEEP_SCREEN_ON`, `WindowManager.LayoutParams.screenBrightness`) for `SCREEN_CFG` (`142`)
- Native blur / translucent scrim (`RenderEffect` on API 31+ with fallback scrim) for `BLUR` (`143`)
- Unified permissions status (`checkSelfPermission`) for `PERM_QUERY` (`144`) → event `71`
- Deep link `Intent.ACTION_VIEW` URI forwarding emitting event `70`

## Algorithm and invariants

- Compiles directly against `android.jar` with zero third-party Gradle dependencies.
- All JNI callbacks dispatch safely via `PuduBridge.deliver` / `PuduBridge.deliverWords`.

## Resolved Grill Log

- **Q:** Why use only standard Android SDK classes? **A:** Preserves Pudu's zero-Gradle, single-command APK build pipeline (`javac` + `d8`).

## Referenced by

[[Std Mobile Platform]] · [[iOS Host Platform]]
