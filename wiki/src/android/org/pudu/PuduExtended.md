---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduExtended.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, system, ui]
aliases: [Android Extended Services]
---

# Android Extended Services

## Purpose and interface

Extended native services for a Pudu Android app: application metadata, screen-capture policy,
cellular radio generation and carrier, system bar colors and contrast, a splash overlay that can
be held or faded out, an Apple sign-in fallback, and saving images or videos to the media library.

Notable entry points:

- `appInfo(tag)` reports the bundle identifier, version, build number and name, separated by tabs.
- `screenCapture(flags)` sets bit 0 to apply the secure-window flag. Bit 1, screenshot observation,
  is served by [[PuduCapture]] (#1301).
- `systemUi(rootBgRgba, navBarRgba, barStyle)` sets the root window background and the navigation
  bar color.
- `splashHide(hide, fadeMs)` holds the splash overlay or dismisses it with a fade.
- `appleAuth(...)` reports unavailable on Android, so callers use the browser-based auth session.

## Grill Log

- **Q:** Why does the Apple sign-in entry point report unavailability on Android? **A:** The provider exists only on iOS, and the file's comment directs callers to the browser-based auth session instead.
- **Q:** Why are screen-capture policies a bit set? **A:** The two policies are independent, so one integer carries both without a second call.

## Referenced by

[[Android Host]]
