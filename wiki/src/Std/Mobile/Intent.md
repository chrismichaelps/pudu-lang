# Std.Mobile.Intent

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Intent.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Opens native system settings screens (`AppSettings`, `Wifi`, `Bluetooth`, `Location`, `Notifications`, `Display`, `Sound`, `Accessibility`) or launches a custom Android `Intent` action + URI over `LAUNCH_INTENT = 178` / `View.IntentResult`.

## Factory Dispatch

`TARGET_CODE` (`Map[Target, UInt32]`) maps each `Target` variant to its wire code (`1..8`), with `0u32` reserved for custom action/URI launches.

## Grill Log

- **Q:** How does iOS handle settings targets that do not have a public per-pane URL scheme?
  **A:** Resolved. iOS opens `UIApplicationOpenNotificationSettingsURLString` (iOS 16+) for `Notifications` and `UIApplicationOpenSettingsURLString` for all other settings targets.

## Referenced by

[[src/Std/_MOC]]
