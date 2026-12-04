---
type: handoff
status: ACTIVE
issue: 1098
aliases: [Restore State]
---

# Restore State

Implementer owns the KEEP instruction (150) and the RESTORED event (76) that carry a program's text across a system end of the application: the `keep` writer and `System.keep` in the standard library, the RESTORED decoding, the iOS and Android host handlers and the iOS application delegate state methods, the Android bridge, system and activity saved state, the fixture and its data spec. Role transition: the Language Architect's decision that the kept text is an opaque text, held in memory and returned once at launch, is taken as fixed for this slice. Independent Language Architect review and Forensic Guardian wiki-parity review are pending.

## Scope

KEEP 150 with a length-prefixed text; RESTORED 76 with the text, decoded as `View.Restored`; the instruction bound 151 on both hosts; the iOS classic application delegate methods (both state permissions return YES, the encode and decode methods use the key `pudu.kept`); the Android keep bridge, `PuduSystem` holding the text, and `PuduActivity` saving and restoring it under `pudu.kept`; fixture checks 14 and 15, with the data spec at 15.

## Owned files

- `packages/pudu/v0.1/lib/Std/Mobile/Stream.pudu`, `lib/Std/Mobile/System.pudu`, `lib/Std/Mobile/Events.pudu`, `lib/Std/Mobile/View.pudu`
- `packages/pudu/v0.1/cbits/pudu_ios_nodes.h`, `cbits/pudu_ios_events.h`, `cbits/pudu_ios_system.h`, `cbits/pudu_ios_host.m`
- `packages/pudu/v0.1/cbits/pudu_android_kinds.h`, `cbits/pudu_android_routes.h`, `cbits/pudu_android_host.c`
- `packages/pudu/v0.1/android/org/pudu/PuduBridge.java`, `PuduSystem.java`, `PuduActivity.java`
- `test-fixtures/stdlib/UsesMobileSystem.pudu` and `test/Pudu/Compiler/Program/Eval/DataSpec.hs`

## Known limits

Neither host has run the restoration path. The Android activity has not been stopped with the process ended and then reopened on a device, and the iOS path has not been stopped under the debugger. The fixture checks the KEEP words and the RESTORED decoding; the host handlers and the saved-state methods are source evidence only.

## Exact next action

On an Android device with "Don't keep activities" on, and on an iPhone simulator using the debugger's stop after backgrounding, keep a text, return to the program, and record that Restored arrives once; then force-quit and confirm it does not.

## Referenced by

[[handoffs/_MOC]] · [[Std Mobile Stream]] · [[Std Mobile Events]] · [[Std Mobile System]] · [[pudu-ios-host]] · [[PuduActivity]] · [[Uses Mobile System]] · [[NATIVE-MOBILE]]
