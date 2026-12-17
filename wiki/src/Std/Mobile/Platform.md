---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Platform.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "Std"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, platform, networking, biometrics]
aliases: [Std Mobile Platform]
---

# Std Mobile Platform

## Purpose and interface

Typed data structures, constants, and decoders for the mobile platform services introduced in `#1067`:
- Keyboard frame & height reporting (`KeyboardInfo`, `decodeKeyboard`, event `65`)
- Network reachability (`NetInfo`, `decodeNet`, opcode `136` → event `66`)
- Native WebSockets (`WS_OPENED` 0, `WS_MESSAGE` 1, `WS_CLOSED` 2, `WS_ERROR` 3; opcodes `137..139` → event `67`)
- Biometric authentication (`BIOMETRIC = 140` → event `68`)
- Local notifications (`NOTIFY = 141` → event `69`)
- Screen wake-lock & brightness (`SCREEN_CFG = 142`)
- Native blur / vibrancy (`BLUR = 143`, `BLUR_NONE` 0, `BLUR_ULTRA_THIN` 1, `BLUR_THIN` 2, `BLUR_REGULAR` 3, `BLUR_THICK` 4)
- Unified permissions status query (`PERM_QUERY = 144` → event `71`). Kinds: `PERM_NOTIFICATIONS` 0, `PERM_CAMERA` 1, `PERM_PHOTOS` 2, `PERM_LOCATION` 3, `PERM_MICROPHONE` 4. States: `PERM_UNDETERMINED` 0, `PERM_GRANTED` 1, `PERM_DENIED` 2, `PERM_RESTRICTED` 3.

## Algorithm and invariants

- Bitmasks and integer codes match `pudu_ios_platform.h` and `PuduPlatform.java` 1-to-1.
- All opcodes (`136..144`) and event codes (`65..71`) occupy a collision-free range above `#1065` (`129..135`, `61..64`).

## Grill Log

- **Q:** Why return keyboard height in milli-points? **A:** Matches the existing fixed-point convention used across layout, safe area, and display metrics so no floating-point precision loss occurs across the binary stream.
- **Q:** Why implement Android WebSockets without external library dependencies? **A:** Pudu compiles standalone APKs directly from `javac` + `d8` with zero Gradle dependency graphs; keeping a minimal RFC 6455 client inside `PuduPlatform.java` preserves zero-dependency builds.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile Stream]] · [[Std Mobile Events]] · [[Std Mobile App]]
