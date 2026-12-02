---
type: handoff
status: ACTIVE
issue: 1094
aliases: [Open Links]
---

# Open Links

Implementer owns the FOLLOW instruction (149) that opens a URL only in an installed application: the `follow` writer and `openInApp` in the standard library, the iOS and Android host handlers, the bridge method, the fixture and its data spec. Role transition: the Language Architect's decision that FOLLOW answers OPENED (25) and adds no event is taken as fixed for this slice. Independent Language Architect review and Forensic Guardian wiki-parity review are pending.

## Scope

FOLLOW 149 with the tag and the URL text; OPENED answers `true` when an installed application opened the URL and `false` when none claims it or the URL has no scheme. iOS opens with `UIApplicationOpenURLOptionUniversalLinksOnly`. Android starts `ACTION_VIEW` with `FLAG_ACTIVITY_REQUIRE_NON_BROWSER` on API 30 and later, and compares the resolved handler with the default browser below API 30. The instruction bound is 150 on both hosts. Numbering as in [[NATIVE-MOBILE]].

## Owned files

- `packages/pudu/v0.1/lib/Std/Mobile/Stream.pudu`, `lib/Std/Mobile/System.pudu`
- `packages/pudu/v0.1/cbits/pudu_ios_nodes.h`, `cbits/pudu_ios_system.h`, `cbits/pudu_ios_host.m`
- `packages/pudu/v0.1/cbits/pudu_android_kinds.h`, `cbits/pudu_android_routes.h`, `cbits/pudu_android_host.c`
- `packages/pudu/v0.1/android/org/pudu/PuduBridge.java`, `android/org/pudu/PuduSystem.java`
- `test-fixtures/stdlib/UsesMobileSystem.pudu`
- `test/Pudu/Compiler/Program/Eval/DataSpec.hs`

## Known limits

The Android path has not run on a device or an emulator. The below-API-30 comparison is reasoned from the platform's resolution rules, not observed. The iOS universal-links result depends on an installed application that associates the tested domain; none is recorded here. The mirror pages for `pudu-android-kinds`, `pudu-android-host` and `PuduBridge` were absent and are created in this slice; they describe FOLLOW 149 and the bound 150.

## Exact next action

Run the Links example on an Android device and on an iPhone with an associated-domain application installed, and record whether openInApp reports true and false as expected.

## Referenced by

[[handoffs/_MOC]] · [[Std Mobile Stream]] · [[Std Mobile System]] · [[pudu-ios-system]] · [[PuduSystem]] · [[PuduBridge]] · [[pudu-android-kinds]] · [[pudu-android-host]] · [[Uses Mobile System]] · [[NATIVE-MOBILE]] · [[NATIVE-IOS-UI]]
