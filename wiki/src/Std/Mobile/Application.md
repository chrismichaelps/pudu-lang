# Std.Mobile.Application

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Application.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Queries native application bundle metadata (`CFBundleIdentifier`, `CFBundleShortVersionString`, `CFBundleVersion`, `CFBundleDisplayName` on iOS; `packageName`, `versionName`, `versionCode`, `applicationLabel` on Android) over `APP_INFO = 165` / `View.AppInfo`.

## Grill Log

- **Q:** What delimiter separates the four metadata fields?
  **A:** Resolved. Tab-separated (`bundleId\tversion\tbuild\tname`), matching `View.Dirs` and `View.Localized`.

## Referenced by

[[src/Std/_MOC]]
