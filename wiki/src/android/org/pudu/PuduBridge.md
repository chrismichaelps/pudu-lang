---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduBridge.java"
fidelity: Active
subsystem: "[[Backend]]"
tags: [module, native, android, bridge, jni]
aliases: [PuduBridge, Native Android Bridge]
---

# PuduBridge

## Purpose and interface

The static entry point that the native C side of the Android host calls through JNI. It holds no state of its own. Each method forwards to the class that owns the platform object: [[PuduNavigator]] for the page stack, [[PuduTabs]] for the tab bar, [[PuduLocation]], [[PuduPick]], [[PuduNotify]] and the other service classes for their instructions. Calls arrive on the main thread, as the routes and services handlers are included in the host translation unit `pudu_android_host.c`.

Navigation methods:
- `navigate(...)`: takes the route arrays, the sheet and the fill flags of a checked NAVIGATE. The sheet's style is `int sheetStyle`, the style code of [[Std Mobile Navigation]]: 0 for no sheet, 1 page sheet, 2 full screen, 3 form sheet, 4 half sheet. It replaces the former boolean has-sheet argument, so the JNI signature changes that argument from `Z` to `I`.
- `tabs(...)`: takes the tab arrays, the chosen tab, and the sheet with the same `int sheetStyle` argument.
- `navigationTop()`: the body on top of the screen, the sheet's when one is shown.
- `event(kind, tag, detail, destination, extra)`: queues a platform report for the program, such as POPPED, DISMISSED or SELECTED.

## Behavior

- The bridge does no checking. The C side in [[pudu-android-routes]] refuses a malformed NAVIGATE or TABS before it calls in, so a style code above 4 never reaches `navigate` or `tabs`.
- The style code is passed to the navigator or the tab bar unchanged. Each class maps it to a dialog geometry through `PuduNavigator.styled`.

## Negative Logic

- No state is kept here and no platform call is made directly, apart from forwarding.
- No refusal of a style code. The C side is the only place a stream defect is reported.

## Dependencies and consumers

Called by [[pudu-android-routes]] (NAVIGATE and TABS), [[pudu-android-services]] and the capability handlers of [[pudu-android-capabilities]]. Forwards to [[PuduNavigator]], [[PuduTabs]], [[PuduActivity]] and the service classes. The stream it serves is [[Std Mobile Stream]].

## Resolved Grill Log

- **Q:** Why does the bridge pass the style code and not a dialog? **A:** The bridge stays a thin JNI surface. The style's geometry belongs to the navigator, so one `styled` method serves the stack and the tabs.

## Referenced by

[[PuduNavigator]] · [[PuduTabs]] · [[PuduLocation]] · [[PuduPick]] · [[pudu-android-routes]] · [[pudu-android-services]] · [[Std Mobile Stream]] · [[NATIVE-MOBILE]]
