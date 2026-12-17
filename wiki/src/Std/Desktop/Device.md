---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Desktop/Device.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, desktop, device]
aliases: [Std Desktop Device]
---
# Std Desktop Device

## Purpose and interface

Cross-platform desktop device facts and standard application directories mirroring
`Std.Mobile.Device` for macOS, Linux, and Windows.

Exports:
- `type Platform = MacOs | Linux | Windows`
- `type Directories = { config: Str, data: Str, cache: Str, temp: Str, home: Str }`
- `type Facts = { platform: Platform, locale: Str, zone: Str, reducedMotion: Bool, highContrast: Bool, directories: Directories }`
- `platform() -> Platform`
- `platformName(p: Platform) -> Str`
- `directories(appName: Str) -> Directories`
- `locale() -> Str`
- `timezone() -> Str`
- `facts(appName: Str) -> Facts`

## Invariants and negative logic

- `platformName` dispatches through a `const Map[Platform, Str]` table.
- `directories` resolves OS-standard per-user folders (`Library/Application Support` and `Library/Caches` on macOS, `XDG_CONFIG_HOME`/`XDG_DATA_HOME`/`XDG_CACHE_HOME` on Linux, `APPDATA`/`LOCALAPPDATA`/`TEMP` on Windows) and sanitizes `appName` against path separators.
- `locale` normalizes POSIX tags (`en_US.UTF-8` -> `en-US`) and defaults to `"en-US"`.

## Resolved Grill Log

- **Q:** Why keep `Std.Desktop.Device` pure Pudu instead of adding a new WebView record round-trip? **A:** Standard directories, platform, locale, and timezone are synchronously needed during backend startup (for `Std.Desktop.Storage`, `Std.Desktop.Session`, and `Std.Desktop.Lifecycle`) before any WebView window opens. _Rejected:_ async WebView record query.

## Dependencies and consumers

Uses [[Std Env]] and [[Std Path]]. Consumed by [[Std Desktop Storage]] and desktop applications.

## Grill Log

- **Q:** How is the locale reported?
  **A:** Normalized to a BCP 47 tag, and the time zone falls back to `"UTC"` when none is configured.

## Referenced by

[[src/Std/_MOC]]
