---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Localization.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, locale, unstable]
aliases: [Std Mobile Localization]
---

# Std Mobile Localization

## Purpose and interface

Device locale and regional settings. Marked `@unstable("mobile")`.

- `type Info = { languageTag, regionCode, currencyCode, timezoneId, uses24Hour, usesMetric, isRtl }`.
- `query(reported) -> Bytes`: answered by `View.LocaleInfo`.
- `parse(flags, payload) -> Info`: bit 0 is 24-hour time, bit 1 metric units, bit 2 right-to-left.
  Missing fields default to `en-US`, `US`, `USD` and `UTC`.

## Grill Log

- **Q:** Why do the flags and the text fields arrive separately?
  **A:** The booleans are packed into one integer and the strings are tab separated, so the reply is
  read as a number and a payload rather than one structure.
- **Q:** Why does a missing field default to a fixed value?
  **A:** A partial reply still gives a usable locale, so the default values keep every field present.

## Referenced by

Std Mobile
