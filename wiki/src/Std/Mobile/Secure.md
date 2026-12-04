---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Secure.pudu"
fidelity: Active
tags: [module, stdlib, mobile, security, hardware]
aliases: [Std Mobile Secure]
---

# Std.Mobile.Secure

## Purpose and interface

Hardware-backed encrypted secret storage (iOS Keychain / Android KeyStore AES-256-GCM), live device power/battery/thermal telemetry, and privacy-preserving native media/document picker constants and typed decoders for `Std.Mobile.Stream` (opcodes `145`–`147`) and `Std.Mobile.Events` (events `72`–`74`).

Exports:

- Keychain operations: `KEYCHAIN_GET`, `KEYCHAIN_SET`, `KEYCHAIN_DELETE`.
- Thermal state levels: `THERMAL_NOMINAL`, `THERMAL_FAIR`, `THERMAL_SERIOUS`, `THERMAL_CRITICAL`.
- Media picker kinds: `MEDIA_IMAGE`, `MEDIA_VIDEO`, `MEDIA_DOCUMENT`.
- `PowerInfo` record and `decodePower(percent: Int32, flags: UInt32) -> PowerInfo`.
- Commit builders: `keychainGet`, `keychainSet`, `keychainDelete`, `queryPower`, `pickMedia`.

## Algorithm and invariants

- `decodePower` decodes the host's `flags` bitmask: bit 0 = `charging`, bit 1 = `lowPower`, bits 2..3 = `thermal` level (`0..3`), paired with `percent` (`-1` when unavailable on simulator, `0..100` on hardware).
- Never stores plaintext secrets in user preferences; delegates directly to platform hardware-backed keystores.

## Dependencies and consumers

Consumed by Pudu mobile apps and `[[UsesMobileSecure]]`.

## Resolved Grill Log

- **Q:** Why expose a dedicated `Std.Mobile.Secure` module instead of overloading plain `Prefs`?
  **A:** Plain preferences store unencrypted values in `UserDefaults` / `SharedPreferences`, whereas auth tokens and private keys require hardware-backed encryption (`Security.framework` Keychain on iOS and `AndroidKeyStore` AES-256-GCM on Android). _Rejected:_ storing secrets in plain preferences.

## Referenced by

[[Std/_MOC]] · [[UsesMobileSecure]] · [[CHANGELOG]]
