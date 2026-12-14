---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduEssentials.java"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Native Mobile Targets]]"
tags: [module, host, android, native, java]
aliases: [Android Host Essentials]
---

# Android Host Essentials

## Purpose and interface

Java bridge helper staged beside [[PuduBridge]] realizing the six platform
essential instructions on Android:

- `dirs(tag)`: reports `getFilesDir()`, `getCacheDir()`, and `java.io.tmpdir` via event 61 (`DIRS`).
- `locale(tag)`: reports `Locale.getDefault()`, currency code, `TimeZone.getDefault()`, and `DateFormat.is24HourFormat()` via event 62 (`LOCALIZED`).
- `font(view, path, sizeSp)`: loads a custom `Typeface` from file/asset and applies it to a `TextView`.
- `pref(tag, op, key, value)`: reads/writes/removes fast preferences in `SharedPreferences` (`pudu_prefs`), reporting reads via event 63 (`PREF_VALUE`).
- `inputMode(view, keyboardKind, returnKey, secure, autocap)`: sets `InputType`, `EditorInfo.IME_ACTION_*`, and password transformation on `EditText`.
- `announce(message)` & `a11yQuery(tag)`: calls `announceForAccessibility` and reports reduced-motion, bold-text, touch-exploration, and `fontScale` via event 64 (`A11Y_STATE`).

## Resolved Grill Log

- **Q:** Why a separate helper class instead of expanding `PuduBridge.java`? **A:** Keeps `PuduBridge.java` compact and isolates system-service imports (`SharedPreferences`, `AccessibilityManager`, `Currency`).

## #1108 — text input

`inputMode` sets auto-correct or no-suggestions on text classes. It keeps the multi-line flag a text area already has, since applying a mode used to make a text area single-line. `limited` replaces only the length filter, so other filters on the field stay in place.

## Text flow (#1193)

`textFlow(label, lines, cut, strictness, breaks)` takes the codes of [[Std Mobile Text]]:

- A limit of 1 sets the label to one line. Any other limit sets the line count, where `0` means no limit.
- The ellipsis codes are `0` none, `1` start, `2` middle and `3` end. None clips the label.
- The strictness codes are passed to the platform's line-break style, and the break codes to its line-break word style, from API 33 only. The codes match the platform's own constants: style `0` none, `1` loose, `2` normal, `3` strict; word style `0` none and `1` phrase.

The C host refuses codes out of range before the call. This helper does not check them.

`a11yQuery` sets no visible-borders bit. Android has no such setting, so the `showBorders` field of [[Std Mobile Essentials]] answers false.

## Referenced by

[[Std Mobile Essentials]] · [[Std Mobile Text]] · [[Native Toolchain Host Sources]]
