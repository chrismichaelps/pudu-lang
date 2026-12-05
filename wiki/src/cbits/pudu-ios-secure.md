---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_secure.h"
fidelity: Active
tags: [module, cbits, ios, mobile, security]
aliases: [pudu_ios_secure.h]
---

# pudu_ios_secure.h

## Purpose and interface

Native iOS host handlers for `PUDU_UI_KEYCHAIN` (145), `PUDU_UI_POWER_QUERY` (146), and `PUDU_UI_MEDIA_PICK` (147) backed by Apple `Security.framework`, `UIDevice` / `NSProcessInfo`, and `PHPickerViewController` / `UIDocumentPickerViewController`.

## Algorithm and invariants

- `pudu_do_keychain` uses `kSecClassGenericPassword` scoped by `service` and `account` with `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` and posts `PUDU_UI_KEYCHAIN_VALUE` (72).
- `pudu_do_power_query` reads `UIDevice.currentDevice` battery percentage/state and `NSProcessInfo.processInfo` low-power and thermal state, posting `PUDU_UI_POWER_STATE` (73).
- `pudu_do_media_pick` launches `PHPickerViewController` (no photo-library permission prompt required) or `UIDocumentPickerViewController` and posts `PUDU_UI_MEDIA_PICKED` (74).

## Resolved Grill Log

- **Q:** Why use `PHPickerViewController` instead of `UIImagePickerController`?
  **A:** `PHPickerViewController` runs out-of-process with built-in privacy isolation and requires zero photo-library permission prompts on iOS 15+. _Rejected:_ legacy `UIImagePickerController`.

## Referenced by

[[Std Mobile Secure]] · [[CHANGELOG]]
