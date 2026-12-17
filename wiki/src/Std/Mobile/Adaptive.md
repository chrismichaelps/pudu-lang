---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Adaptive.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, layout]
aliases: [Std Mobile Adaptive]
---
# Std Mobile Adaptive

## Purpose and interface

Responsive size-class layout policy derived from `Std.Mobile.Scene.Size` (`Compact`, `Regular`,
`Expanded`) without model tables.

Exports:
- `type Breakpoint = Compact | Regular | Expanded`
- `breakpoint(size: &Scene.Size) -> Breakpoint`
- `choose[T](size: &Scene.Size, compact: T, regular: T, expanded: T) -> T`
- `columns(size: &Scene.Size, compact: UInt32, regular: UInt32, expanded: UInt32) -> UInt32`
- `split(size: &Scene.Size, primary: View.View, secondary: View.View) -> View.View`
- `contentWidth(size: &Scene.Size, maxWidth: Int32) -> Int32`

## Invariants and negative logic

- Breakpoints derive solely from `size.width` and `size.horizontal` (`Expanded` at `width >= 960`, `Regular` when `horizontal == Scene.Regular` or `width >= 600`, else `Compact`).
- `columns` guarantees at least `1u32` column.
- `contentWidth` never exceeds `size.width` or `maxWidth`, and returns `0i32` for non-positive inputs.

## Grill Log

- **Q:** Why layer size-class policy in pure Pudu over `Scene.Size`? **A:** Both iOS and Android already deliver `Scene.Size` and `Scene.Insets` via `Resized` and `SafeArea`; keeping policy pure guarantees deterministic layout across phone, tablet, and split-screen windows. _Rejected:_ platform-specific breakpoint tables.

## Dependencies and consumers

Uses [[Std Mobile Scene]] and [[Std Mobile View]]. Consumed by mobile applications.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile View]]
