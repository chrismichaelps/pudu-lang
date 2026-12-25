---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduCapture.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, screen-capture, security]
aliases: [Android Capture]
---

# PuduCapture

## Purpose and interface

Screenshot observation on the Android host. The program side is [[Std Mobile ScreenCapture]]. Bit 1 of the screen-capture policy in [[PuduExtended]] is served here.

```java
final class PuduCapture
static void observe(on)
```

`observe` takes whether observation is on.

## Behaviour

- On API level 34 and later, `observe` registers the activity's screen capture callback. A screenshot taken while the callback is registered reports SCREENSHOT, the `View.Screenshot` event.
- On older systems, a request to observe answers `Unsupported` through [[PuduRefusal]] for the screen-capture request.

## Invariants

- The screen capture callback type is named only in this class.
- Observation is reported only from the callback that this class registers.

## Negative Logic

- No observation below API level 34. The request answers `Unsupported` instead.
- No screenshot report from any other class.

## Dependencies and consumers

Depends on the activity's screen capture callback registration of API level 34, [[PuduActivity]] for the activity, and [[PuduRefusal]]. Called from the screen-capture policy of [[PuduExtended]]. Program side: [[Std Mobile ScreenCapture]]. The refusal is decoded by [[Std Mobile Unavailable]].

## Resolved Grill Log

Resolved 2026-12-24, refs #1301.

- **Q:** Why is observation in its own class? **A:** The callback type does not exist before API level 34. A class that names the type fails to load on older systems, so the other extended services would fail with it. Keeping the type in this class confines the failure to observation.
- **Q:** Why answer `Unsupported` rather than do nothing? **A:** The program asked for observation and must be able to tell that it did not start. Silence would look the same as a device with no screenshots.

## Referenced by

[[src/android/_MOC]] · [[PuduExtended]] · [[PuduActivity]] · [[PuduRefusal]] · [[Std Mobile ScreenCapture]] · [[Std Mobile Unavailable]]
