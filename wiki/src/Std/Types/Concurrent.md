---
type: module
path: "@root/lib/Std/Types/Concurrent.pudu"
fidelity: Active
domain: "[[Pudu Standard Library]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
depth_score: 0.76
depth_status: DEEP
tags: [module, std, types, template, concurrency]
aliases: [Std Types Concurrent]
---

# Std Types Concurrent

## Purpose

Compile-time type templates for extracting channel, one-shot, watch, receive, select, and task payload types and constructing worker stage and message envelope types over `Std.Channel`.

## Interface

Exports `ChannelItem`, `OneShotItem`, `WatchItem`, `ReceiveItem`, `SelectItemPayload`, `TaskPayload`, `WorkerFn`, `AsyncWorkerFn`, `MessageEnvelope`, `BroadcastChannels`, and `ChannelMap`.

## Governance

- Pure compile-time: expands to standard Pudu types before resolution and native C11 emission.
- Grounded directly in `Std.Channel` (`Channel`, `OneShot`, `Watch`, `Receive`, `SelectItem`) and built-in `Task`.
- Annotated with `@since("0.1.5")`.

## Grill Log

- **Q:** Why keep concurrency templates in `Std.Types.Concurrent` rather than `Std.Channel`? **A:** Keeping type-level algebra under `Std.Types.*` preserves a clean dependency direction (`Std.Channel` stays runtime-only; `Std.Types.Concurrent` imports `Std.Channel` without introducing cycles). _Rejected:_ mixing template declarations into `Std.Channel`.

## Referenced by

[[Std Types]] · [[Std Channel]] · [[ADR-0034-templates-and-extends]]
