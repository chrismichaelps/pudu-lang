---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_jni.h"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, jni, native]
aliases: [Android JNI Header]
---

# Android JNI Header

## Purpose and interface

The platform side of the Android host as the native code sees it. It holds the virtual machine, the
environment of the calling thread, the activity and its root group, and the calls the host makes
into framework views.

Every view call runs on the main thread. The program thread posts commits and waits for events.
A platform exception raised during a host call is a defect in the host. It is reported and treated as
fatal, the same way a malformed event stream is.

## Grill Log

- **Q:** Why is a platform exception during a host call fatal? **A:** The host makes these calls itself,
  so an exception there means the host is wrong, not the program.
- **Q:** Why do only the main thread's calls touch views? **A:** The platform requires view work on
  the main thread, so the program thread only posts work and waits.

## Referenced by

[[Android Host]]
