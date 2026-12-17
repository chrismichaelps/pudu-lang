---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduTests.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, test, capability]
aliases: [Android Capability Self-Test]
---

# Android Capability Self-Test

## Purpose and interface

The capability self-test for the Android host, which follows the same script as the iOS host. It
takes the second choice of the shown alert, fires each gesture on the first control that carries
it, picks the second item of a context menu, reports a resign and a return to the active state,
and taps Add twice. The program's view of the outcome is reported after the test ends.

`capabilities()` runs the script, `reportAccess()` reports the access state of the device, and
`views(top)` collects the views of a tree so the script can find its controls.

Events: `STOPPED` (2) ends the test and `LIFECYCLE` (12) reports a lifecycle change.

## Grill Log

- **Q:** Why does the script follow the iOS host? **A:** The file's own comment states that the iOS host runs the same steps, so both hosts are exercised the same way.
- **Q:** Why report only after the script ends? **A:** Gestures and dialogs are asynchronous, and a mid-run report would show a partial state.

## Referenced by

[[Android Host]]
