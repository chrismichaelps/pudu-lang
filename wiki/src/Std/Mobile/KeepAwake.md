---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/KeepAwake.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, screen, unstable]
aliases: [Std Mobile KeepAwake]
---

# Std Mobile KeepAwake

## Purpose and interface

Stops the screen from dimming or sleeping while active. Marked `@unstable("mobile")`.

- `activate() -> Bytes`, `deactivate() -> Bytes`, `set(enabled) -> Bytes`.

On iOS this sets the idle timer, and on Android it sets the keep-screen-on window flag.

## Grill Log

- **Q:** Why does `activate` and `deactivate` both exist beside `set`?
  **A:** The two named calls read clearly at a call site that is only ever switching in one direction,
  and `set` covers a state held in a variable.

## Referenced by

Std Mobile
