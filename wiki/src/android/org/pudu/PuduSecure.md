---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduSecure.java"
fidelity: Active
tags: [module, android, mobile, security]
aliases: [PuduSecure]
---

# PuduSecure

## Purpose and interface

Native Android host implementation for `Std.Mobile.Secure`: hardware-backed `AndroidKeyStore` AES-256-GCM secret storage (`keychain`), `BatteryManager` + `PowerManager` power/thermal telemetry (`powerQuery`), and `ACTION_OPEN_DOCUMENT` media/document picker (`mediaPick`).

## Algorithm and invariants

- `keychain` generates or loads a non-exportable `AES/GCM/NoPadding` key under alias `pudu_secure_aes_key` in `AndroidKeyStore`, encrypts values with a fresh 12-byte GCM IV, and stores Base64 ciphertext in `MODE_PRIVATE` `SharedPreferences`.
- `powerQuery` reads `BatteryManager.BATTERY_PROPERTY_CAPACITY`, `isCharging()`, `PowerManager.isPowerSaveMode()`, and `getCurrentThermalStatus()` (API 29+), reporting `POWER_STATE` (73).
- `mediaPick` launches `Intent.ACTION_OPEN_DOCUMENT` filtered by MIME type and reports `MEDIA_PICKED` (74).

## Resolved Grill Log

- **Q:** Why use `AndroidKeyStore` directly via JDK/Android SDK classes instead of adding Jetpack Security Gradle dependencies?
  **A:** Pudu's Android toolchain compiles zero-dependency Java directly with `javac` + `d8` with no Gradle overhead; `javax.crypto.Cipher` + `android.security.keystore.KeyGenParameterSpec` is built into every Android API 23+ device. _Rejected:_ external AAR dependencies.

## Referenced by

[[Std Mobile Secure]] · [[CHANGELOG]]
