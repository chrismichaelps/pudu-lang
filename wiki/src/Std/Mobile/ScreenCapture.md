# Std.Mobile.ScreenCapture

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/ScreenCapture.pudu`
- Layer: Mobile Security Services (depends on `Std.Mobile.Stream`)

## Purpose

Controls screenshot and screen-recording protection (`FLAG_SECURE` on Android; secure layer shielding on iOS) and screenshot detection (`UIApplicationUserDidTakeScreenshotNotification` on iOS; `ScreenCaptureCallback` on Android) over `SCREEN_CAPTURE = 166` / `View.Screenshot`.

## Grill Log

- **Q:** Should protection and screenshot observation be independent flags?
  **A:** Resolved. Bit 0 controls capture prevention and bit 1 controls screenshot event observation (`View.Screenshot`).

## Referenced by

[[src/Std/_MOC]]
