---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_essentials.h"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Native Mobile Targets]]"
tags: [module, host, ios, native, objective-c]
aliases: [iOS Host Essentials]
---

# iOS Host Essentials

## Purpose and interface

Private Objective-C header included by [[iOS Host Adapter]] realizing the six
platform essential instructions on iOS:

- `pudu_do_dirs` (129): queries `NSSearchPathForDirectoriesInDomains` (Documents, Caches) and `NSTemporaryDirectory()` and queues `PUDU_UI_DIRS` (61).
- `pudu_do_locale` (130): queries `NSLocale.currentLocale`, `NSTimeZone.localTimeZone`, and 24-hour clock format and queues `PUDU_UI_LOCALIZED` (62).
- `pudu_do_font` (131): registers a custom `.ttf`/`.otf` font via `CTFontManagerRegisterFontsForURL` and applies it at the requested point size to a text node.
- `pudu_do_pref` (132): reads, writes, or removes fast string preferences in `NSUserDefaults.standardUserDefaults`, queuing `PUDU_UI_PREF_VALUE` (63) on reads.
- `pudu_do_input_mode` (133): configures `keyboardType`, `returnKeyType`, `secureTextEntry`, and `autocapitalizationType` on `UITextField` / `UITextView`.
- `pudu_do_announce` (134) & `pudu_do_a11y_query` (135): posts `UIAccessibilityAnnouncementNotification` and reports `reduceMotion`, `boldText`, `voiceOverRunning`, and Dynamic Type font scale via `PUDU_UI_A11Y_STATE` (64).

## Resolved Grill Log

- **Q:** Why a dedicated header? **A:** Keeps `pudu_ios_host.m` below the 500-line ceiling while grouping all six platform-essential handlers in one cohesive unit.

## #1108 — text input

`INPUT_MODE` reads the correction flag and the limit, which are the sixth and seventh operands. The flag sets autocorrection and spell checking, and a flag above 1 is a stream defect. The limit is stored on the view through `pudu_set_limit`.

## Referenced by

[[iOS Host Adapter]] · [[Std Mobile Essentials]] · [[Native Toolchain Host Sources]]
