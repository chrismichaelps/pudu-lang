---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_host.c"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Native Mobile Targets]]"
tags: [module, host, android, native, dispatch, jni]
aliases: [Android Host, pudu-android-host, pudu_android_host.c]
---

# pudu_android_host.c

## Purpose and interface

The Android host translation unit. It starts the program, applies the streams the program produces to the platform views, and returns the events to the program through the JNI bridge. It includes the private headers of the Android host: [[pudu-android-kinds]], [[pudu-android-routes]], [[pudu-android-services]] and [[pudu-android-capabilities]]. The compiler stages it with the other private host sources ([[Native Toolchain Host Sources]]).

## Behavior

- The instruction table is a dispatch table keyed by code, bounded by `PUDU_UI_INSTRUCTIONS` of [[pudu-android-kinds]].
- `pudu_do_reset` resets the theme, sets the appearance to 0 and calls `PuduBridge.root` with no view, which closes the tabs and the navigator, so RESET returns the host to the screen a program starts with. It then repaints the ground, the host's own views and the status bar with the platform tones.
- The FOLLOW row (149) calls `pudu_do_follow` of [[pudu-android-routes]], which passes the tag and the URL to `PuduBridge.follow`. The answer is reported as OPENED (25) by the Java side.
- The KEEP row (150) calls `pudu_do_keep` of [[pudu-android-routes]], which passes the text to `PuduBridge.keep`. The IMMERSIVE row (151) calls `pudu_do_immersive` of [[pudu-android-routes]], which passes the flag to `PuduBridge.immersive`. The bound is `PUDU_UI_INSTRUCTIONS`, now 152.
- A code outside the table is refused as an unknown instruction by the same path as the other instructions.
- `start` paints the surface once before the program runs, so a program that sets no theme still gets the ground its text colors assume.
- A repaint passes Surface, Accent and Ink to the bridge's `surface` method, which records them for the host's own views.

## Invariants

- Each instruction row dispatches to exactly one handler.
- The table bound equals `PUDU_UI_INSTRUCTIONS`, so a row beyond the bound is never read.

## Negative Logic

- No application logic. The host only decodes instructions and calls the bridge.
- No browser fallback for FOLLOW. The row forwards to the non-browser handler in [[PuduSystem]].

## Dependencies and consumers

Depends on the JNI bridge of [[PuduBridge]] and the event queue of the Android event queue. Consumers: the Android build, which embeds this file, and the program side [[Std Mobile Stream]].

## Resolved Grill Log

- **Q:** Why raise the bound instead of reusing a free low code? **A:** Codes are never reused; the table bound follows the highest code. A reused code would give an old stream a new meaning on one host only.

- **Q:** Why repaint on RESET? **A:** A program that sets no theme sends no THEME, so without it the previous program's ground stays.

## #1108 — text input

`INPUT_MODE` reads the correction flag and the limit. A flag above 1, or a limit past the signed 32-bit range, is a stream defect.

## Text flow and covered scroll areas (#1193)

- TEXT_FLOW (211) dispatches to `pudu_do_text_flow`, which refuses a node that is not a label, an ellipsis code above 3, a strictness code above 3, a break code above 1 and a limit past the signed 32-bit range. It calls `PuduBridge.textFlow` with the view and the four codes.
- SCROLL_COVER (212) dispatches to `pudu_do_scroll_cover`, which refuses a node whose kind is neither a scroll viewport nor a list, with `covered a node that does not scroll:` followed by the id. It calls `PuduBridge.scrollCover` with the view and the cover in points.
- The bound is `PUDU_UI_INSTRUCTIONS`, now 213.

## Referenced by

[[src/cbits/_MOC]] · [[pudu-android-kinds]] · [[pudu-android-routes]] · [[PuduBridge]] · [[NATIVE-MOBILE]] · [[pudu-live-screen]]
