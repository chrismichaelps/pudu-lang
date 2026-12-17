# Std.Mobile.Splash

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Splash.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Controls holding and smoothly dismissing the native launch splash overlay over `SPLASH_HIDE = 169` so applications can finish loading fonts, auth state, or initial data without flashing an unstyled frame.

## Grill Log

- **Q:** What happens if `hide` is called when no splash overlay is active?
  **A:** Resolved. Both hosts treat `hide` as an idempotent no-op when already hidden.

## Referenced by

[[src/Std/_MOC]]
