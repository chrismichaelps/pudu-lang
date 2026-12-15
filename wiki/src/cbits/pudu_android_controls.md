---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_controls.h"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, controls, native]
aliases: [Android Controls Header]
---

# Android Controls Header

## Purpose and interface

Declares the platform controls of the Android host. There is one factory per control kind, the
setters each kind accepts, and the self-test actions that drive a kind and read back its state.

Factories run on the main thread and answer local references. The host holds each node globally.
Listeners queue their events through the bridge. A value the host sets is applied quietly, so it
never comes back as an event that the person did not cause.

The header includes the event, platform-bridge and theme headers of the Android host.

## Grill Log

- **Q:** Why does a host-set value not echo back as an event? **A:** A value the program sets is
  applied without notifying listeners, so the program does not receive its own change as a
  person's action.
- **Q:** Why do factories run on the main thread? **A:** Views may only be created and changed on
  the main thread, and the program thread receives the resulting node reference.

## Referenced by

[[Android Host]]
