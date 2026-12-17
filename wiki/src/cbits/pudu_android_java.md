---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_java.h"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, jni, bridge]
aliases: [Android Platform Bridge Header]
---

# Android Platform Bridge Header

## Purpose and interface

Reaches any Android platform class through the native interface. A program can name a class,
constructor, method, field, array or string from its foreign declarations.

Platform objects cross as owned handles: numbered references that the program releases. A handle of
zero is null. Arguments cross as one byte buffer of tagged values, so a single native entry point serves
every platform signature. The tags are:

| Tag | Type | Width |
|---|---|---|
| Z | boolean | 1 byte |
| B | byte | 1 byte |
| C | char | 2 bytes |
| S | short | 2 bytes |
| I | int | 4 bytes |
| J | long | 8 bytes |
| F | float | 8 bytes, rounded once to float |
| D | double | 8 bytes |
| L | handle | 8 bytes |
| T | text | 4-byte length, then UTF-8 |

All values are little-endian. A call made with the main-thread flag set runs on the main thread,
and the program waits for it. A platform exception does not escape: the call answers zero, and the
next call reports the failure.

## Grill Log

- **Q:** Why one entry point for every signature? **A:** Each call describes its arguments with tags, so the native side needs no separate stub for each platform method.
- **Q:** Why does a platform exception not abort the program? **A:** The call answers zero and the next call to `pudu_java_failure` returns the exception's text, so the program decides how to report it.

## Referenced by

[[Android Host]]
