# Std.Mobile.QuickActions

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/QuickActions.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Registers dynamic home-screen app icon shortcuts (`UIApplicationShortcutItem` on iOS, `ShortcutManager` on Android) over `QUICK_ACTIONS = 182` and receives activations via `View.QuickAction(id)` (`93`).

## Grill Log

- **Q:** How are multiple shortcuts encoded on the wire?
  **A:** Resolved. Newline-separated records of `id\ttitle\tsubtitle\ticon`, with an empty string clearing all dynamic shortcuts.

## Referenced by

[[src/Std/_MOC]]
