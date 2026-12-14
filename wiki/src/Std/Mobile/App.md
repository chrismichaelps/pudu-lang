---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/App.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Std]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, app, dx]
aliases: [Std Mobile App]
---

# Std Mobile App

## Purpose and interface

High-level declarative application loop and fluent view builders over [[Std Mobile View]] and [[Std Mobile Host]]. Eliminates manual `View.mount`/`View.update`/`Host.apply`/`Host.wait` boilerplate while compiling down to the exact same zero-overhead binary instruction stream.

Exports:
- `run[S](initial: S, render: fn(&S) -> View.View, handle: fn(S, View.Event) -> S) -> ()`
- `runWith[S](initial: S, setup: fn(&View.Mounted) -> Array[UInt8], render: fn(&S) -> View.View, handle: fn(S, View.Event) -> (S, Array[UInt8])) -> ()`
- `typed(input, inner)`: wraps a field, search field or text area in an [[Std Mobile Input]] value, adding no node (#1108).
- `flowing(chosen: Text.Flow, inner)` wraps a label and `covered(heightMilli, inner)` wraps a scroll viewport or list, each adding no node (#1193).
- Fluent view constructors & modifiers: `label`, `button`, `column`, `row`, `field`, `toggle`, `scroll`, `named`, `styled`, `painted`, `surfaced`, `animated`, `refreshing`, `memo`, `slider`, `stepper`, `segments`, `symbol`, `image`, `typed`, `flowing`, `covered`.

## Algorithm and invariants

- `run` mounts the initial view once via `View.mount`, applies the initial stream via `Host.apply`, then loops on `Host.wait()`.
- On `View.Stopped`, the loop terminates cleanly.
- On every other event, `handle` produces the next state (and optional side-effect command bytes in `runWith`), `render` computes the next view tree, `View.update` emits only the minimal diff, and `Host.apply` commits the diff + command bytes in one native call.

## Resolved Grill Log

- **Q:** Does `Std.Mobile.App` introduce a separate virtual DOM or runtime layer? **A:** No. Every fluent helper directly constructs a `Std.Mobile.View.View` value and `run` directly drives `View.mount`/`View.update`/`Host.apply`. _Rejected:_ a separate retained component tree.
- **Q:** Why provide both `run` and `runWith`? **A:** Simple apps only need pure state transitions (`run`), while apps issuing platform commands (`Stream.netQuery`, `Stream.wsOpen`, `Stream.biometric`, etc.) attach command streams cleanly in `runWith` without breaking out of the declarative loop.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile View]] · [[Std Mobile Host]] · [[Std Mobile Platform]]
