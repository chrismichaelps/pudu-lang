---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_wave6.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, contacts, calendar, locale]
aliases: [iOS Wave Six Header]
---

# iOS Wave Six Header

## Purpose and interface

Native iOS platform handlers grouped as the sixth wave of services:

| Opcode | Handler |
|---|---|
| 194 | keep the screen awake |
| 195 to 197 | contacts create, read and delete |
| 198 to 199 | calendar read and delete |
| 200 | haptic feedback |
| 201 | locale information |
| 202 | dynamic font loading |

Each handler is a static function that reads its arguments from the stream. Work that touches the
user interface is dispatched to the main queue. The keep-awake handler, for example, sets the idle
timer on the shared application object from the main queue.

The Android counterpart is [[Android Host]], which provides the same services through its own
wave-six bridge.

## Grill Log

- **Q:** Why dispatch the keep-awake change to the main queue? **A:** The shared application object
  may be changed only on the main thread, and the stream is read on the program thread.
- **Q:** Why are contacts, calendar and haptics grouped into one file? **A:** They were added in the
  same wave and share the same argument reading pattern.

## Referenced by

[[iOS Host Adapter]]
