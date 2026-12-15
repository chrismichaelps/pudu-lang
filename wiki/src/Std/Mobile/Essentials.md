---
type: module
path: "@root/lib/Std/Mobile/Essentials.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, native, platform]
aliases: [Std Mobile Essentials]
---

# Std Mobile Essentials

## Purpose and interface

High-level typed helpers and parsers for core mobile platform essentials:
sandboxed directories (`DIRS` 129), localization (`LOCALE` 130), runtime custom
fonts (`FONT` 131), fast key-value preferences (`PREF` 132), keyboard input
modes (`INPUT_MODE` 133), and accessibility announcements/queries (`ANNOUNCE`
134, `A11Y_QUERY` 135).

Exports:
- `Dirs`: `{ documents: Str, caches: Str, temp: Str }` and `parseDirs(payload: Str) -> Option[Dirs]`
- `LocaleInfo`: `{ language: Str, region: Str, currency: Str, timeZone: Str, uses24Hour: Bool }` and `parseLocale(payload: Str) -> Option[LocaleInfo]`
- `A11yInfo`: `{ reduceMotion: Bool, boldText: Bool, screenReader: Bool, showBorders: Bool, fontScalePermille: Int32 }` and `decodeA11y(flags: UInt32, fontScalePermille: Int32) -> A11yInfo`
- `showBorders` is flag bit 8, set when iOS button shapes (show borders) is on. Android has no such setting and answers false.
- Keyboard kind constants: `KB_DEFAULT` (0), `KB_EMAIL` (1), `KB_NUMBER` (2), `KB_PHONE` (3), `KB_URL` (4), `KB_DECIMAL` (5)
- Return key constants: `RET_DEFAULT` (0), `RET_DONE` (1), `RET_NEXT` (2), `RET_SEARCH` (3), `RET_SEND` (4), `RET_GO` (5)
- Preference op constants: `PREF_GET` (0), `PREF_SET` (1), `PREF_REMOVE` (2)
- Capitalization constants: `CAP_NONE` (0), `CAP_WORDS` (1), `CAP_SENTENCES` (2), `CAP_ALL` (3)

## Invariants

- Pure parsing and typed constants; no platform calls or I/O.
- Tab-delimited payloads from the host decode deterministically into typed records.

## Grill Log

- **Q:** Why keep fast preferences (`PREF`) separate from secure storage? **A:** App UI settings (onboarding flags, theme choice, last tab) should read/write in microseconds without Keychain or hardware keystore round-trips.
- **Q:** Why return sandboxed directories via a single `DIRS` payload? **A:** One round-trip provides `documents`, `caches`, and `temp` together so callers can open SQLite databases and cache files immediately at startup.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile Stream]] · [[Std Mobile Events]] · [[UsesMobileEssentials Fixture]]
