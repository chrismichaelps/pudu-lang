---
type: module
path: "@root/test/mobile-handlers.mjs"
fidelity: Active
subsystem: "[[Tooling]]"
tags: [test, mobile, android, ios, handlers, gate]
aliases: [Mobile Handlers Gate]
---

# Mobile Handlers Gate

## Purpose and interface

Gate that reads the route tables of the iOS host and the Android host and checks that each mobile
request is served or refused on both. It runs as a gate in `test/gates.sh` and as a step of the CI
workflow. A handler that reads its arguments and returns leaves the program waiting for an answer
that never comes, so the gate fails on such a handler.

## Algorithm and invariants

1. Read the route table of each host: the `[PUDU_UI_*] = pudu_*` entries of the Android native sources
   and of the iOS headers.
2. Every request routed by either host must be routed by both. A request missing on one host fails
   the gate.
3. Each routed handler must be defined and must do work once argument reads and discards are
   taken away.
4. A handler listed in `NOTHING_TO_DO` must do nothing. The list holds two entries: the Android
   badge request, which the launcher answers itself, and the Android review request, because the
   system has no rating prompt. Each entry carries its reason. A listed handler that does work fails
   the gate.
5. On Android, each `PuduBridge` method that the native layer calls must be defined and must not be
   empty. When a bridge method passes the request on to another class, that class's method must not
   be empty either.

## Failure behavior

The gate fails and names the request when a request is routed by one host only, when a handler is
not defined or does nothing, when a listed handler does work, or when a bridge method is missing or
empty. It prints the failing entries and exits unsuccessfully. On success it prints the route
counts and the number of entries in `NOTHING_TO_DO`.

## Resolved Grill Log

Resolved 2026-12-24, refs #1301.

- **Q:** Why follow the native handler into the platform method? **A:** The native handler only forwards the
  request. A platform method with an empty body would pass a check of the native handler alone while
  answering nothing, so the gate reads the method that does the work.
- **Q:** Why a named list for handlers that do nothing? **A:** Some requests need no answer on one
  platform. The list records each such choice with its reason, so the gate fails on a silent
  handler that nobody chose.

## Referenced by

[[src/test/_MOC]] · [[Std Mobile Unavailable]] · [[PuduRefusal]] · [[PuduFence]] · [[PuduJob]] · [[PuduCapture]]
