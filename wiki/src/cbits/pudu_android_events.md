---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_android_events.h"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, events, native]
aliases: [Android Events Header]
---

# Android Events Header

## Purpose and interface

The event queue of the Android host. Listeners on the main thread queue events. The program thread
takes them one at a time in `pudu_ui_wait`, then reads the text, detail and words of the event it
was handed.

The event kinds match the decoder of the standard library's mobile module, as the iOS host's kinds
do. The queue is guarded by a mutex from the thread library.

## Grill Log

- **Q:** Why does the program thread take events one at a time? **A:** Each wait hands the program
  a single event with its text and words, so a handler sees one event at a time in the order the
  listeners queued them.
- **Q:** Why do the event kinds match the iOS host? **A:** The standard library decodes both hosts
  with one table, so a kind number means the same thing on either platform.

## Referenced by

[[Android Host]]
