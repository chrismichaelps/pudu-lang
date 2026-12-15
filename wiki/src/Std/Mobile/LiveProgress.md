# Std.Mobile.LiveProgress

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/LiveProgress.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Displays, updates, and dismisses ongoing live progress notifications (Android ongoing `Notification.Builder.setProgress`, iOS persistent notification/banner update) over `LIVE_PROGRESS = 193`.

## Grill Log

- **Q:** How is an ongoing progress indicator dismissed?
  **A:** Resolved. `dismiss(id)` sends `maxProgress = 0u32`, which cancels the matching notification identifier on both hosts.

## Referenced by

[[src/Std/_MOC]]
