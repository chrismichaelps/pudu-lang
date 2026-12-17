---
type: module
path: "@root/packages/pudu/v0.1/android/AndroidManifest.xml"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, manifest, template]
aliases: [Android Manifest]
---

# Android Manifest

## Purpose and interface

Template for the application manifest of a Pudu Android app. It declares the launcher activity
`org.pudu.PuduActivity`, a broadcast receiver `org.pudu.PuduAlarm`, and a file content provider
`org.pudu.PuduFiles` whose authority is the package name followed by `.files`. The build replaces
the placeholder tokens `PUDU_PACKAGE`, `PUDU_BUILD`, `PUDU_VERSION`, `PUDU_LABEL` and `PUDU_LINKS`
with the app's values.

Permissions requested: internet access, network state, and biometric authentication. The minimum
platform level is 24 and the target level is 37.

## Grill Log

- **Q:** Why does the activity use `singleTask` launch mode? **A:** One activity instance receives
  both the launcher intent and any later intent that carries a link, so the app does not stack
  a second copy of itself.
- **Q:** Why is `extractNativeLibs` set to `false`? **A:** The native library is loaded from the
  installed package rather than copied out to the file system at install time.
- **Q:** Why does `PuduFiles` set `exported` to `false`? **A:** The provider is shared only through
  per-URI grants (`grantUriPermissions`), never to other apps by default.

## Referenced by

[[Android Host]]
