---
type: handoff
status: ACTIVE
issue: 1102
aliases: [Immersive Mode]
---

# Immersive Mode

Implementer owns the immersive instruction on both hosts: IMMERSIVE 151 in the view stream, the iOS root controller flag and system handler, the Android routes, bridge and system class, and the fixture check. Role transition: the Language Architect's contract for `immersive(on: Bool)` in [[Std Mobile System]] and IMMERSIVE 151 in [[Std Mobile Stream]] is taken as fixed for this slice. Independent Language Architect review and Forensic Guardian wiki-parity review are pending.

## Scope

Instruction IMMERSIVE 151 carrying one word, 1 or 0, with the instruction bound 152 on both hosts; `Std.Mobile.Stream.immersive` and `Std.Mobile.System.immersive`; on iOS the status bar, home indicator and deferred edges of the root controller; on Android the system bars through `WindowInsetsController` on API 30 and later and the immersive system UI flags below it; the fixture check in [[Uses Mobile System]] and the data spec expecting 16. Numbering as in [[NATIVE-MOBILE]].

## Owned files

- `packages/pudu/v0.1/cbits/pudu_ios_nodes.h`, `cbits/pudu_ios_scene.h`, `cbits/pudu_ios_system.h`, `cbits/pudu_ios_host.m`
- `packages/pudu/v0.1/cbits/pudu_android_kinds.h`, `cbits/pudu_android_routes.h`, `cbits/pudu_android_host.c`
- `packages/pudu/v0.1/android/org/pudu/PuduBridge.java`, `android/org/pudu/PuduSystem.java`
- `packages/pudu/v0.1/lib/Std/Mobile/Stream.pudu`, `lib/Std/Mobile/System.pudu`
- `test-fixtures/stdlib/UsesMobileSystem.pudu` and the data spec in [[Pudu Compiler Program Eval Data Spec]]

## Known limits

Neither host has run immersive mode on a device or simulator. The iOS path is the root controller's status bar, home indicator and edge deferral; the Android path depends on the API level of the device, so both API branches are unverified. The fixture checks only the encoded words, not the platform effect.

## Exact next action

Turn immersive on in an Ark example on an iPhone and an Android device, and record that the bars hide, an edge swipe reaches the program first, and turning it off restores the status bar style.

## Referenced by

[[handoffs/_MOC]] · [[Std Mobile System]] · [[Std Mobile Stream]] · [[pudu-ios-scene]] · [[pudu-ios-system]] · [[pudu-android-routes]] · [[PuduSystem]] · [[Uses Mobile System]] · [[NATIVE-MOBILE]]
