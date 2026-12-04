---
type: test
path: "@root/test-fixtures/stdlib/UsesMobileNextGen.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Test]]"
grammar: "[[grammar/pudu]]"
tags: [test, fixture, stdlib, mobile, nextgen]
aliases: [UsesMobileNextGen]
---

# UsesMobileNextGen

## Purpose and interface

Two-engine parity fixture verifying `Std.Mobile.App` fluent view builders, `Std.Mobile.Platform` decoders, stream encoders (`136..144`), and event decoders (`65..71`) on both the interpreter and native C11 backend.

## Algorithm and invariants

- Builds a composite view using `App.column`, `App.label`, `App.button`, `App.field`, `App.named`, `App.styled`, `App.painted`, `App.surfaced`, `App.animated`, and mounts it with `View.mount`.
- Encodes all 9 new stream commands (`netQuery`, `wsOpen`, `wsSend`, `wsClose`, `biometric`, `notify`, `screenCfg`, `blur`, `permQuery`) and verifies byte lengths and opcodes.
- Decodes all 6 new events (`Keyboard`, `NetState`, `WsEvent`, `BiometricResult`, `NotifyResult`, `PermState`) and verifies every field.
- Prints `NEXTGEN_OK` on success.

## Resolved Grill Log

- **Q:** Why verify both fluent builders and raw opcodes/events in one fixture? **A:** Guarantees end-to-end coherence between the high-level DX layer (`Std.Mobile.App`) and the low-level binary protocol (`Std.Mobile.Stream` / `Std.Mobile.Events`).

## Referenced by

[[Std Mobile App]] · [[Std Mobile Platform]]

## Incoming links (#978)

The URL check of this fixture decodes kind 30 into `Linked(url)`. The `UrlOpened` decoder named above is no longer part of the fixture, since kind 70 is retired.

Resolved Grill Log: the check pins the single incoming-link kind, so a link that reached the program under a second kind would fail the fixture.
