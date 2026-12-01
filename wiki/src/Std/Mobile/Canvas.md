---
type: module
path: "@root/lib/Std/Mobile/Canvas.pudu"
fidelity: Active
domain: "[[Pudu Native]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, native, ui, graphics]
aliases: [Std Mobile Canvas]
---

# Std Mobile Canvas

## Purpose and interface

Pure fixed-point 2D vector display-list builder for [[Pudu Native]] `CANVAS` (kind 30) surfaces. Renders natively via CoreGraphics/Metal on iOS and Hardware `android.graphics.Canvas`/Skia on Android with zero third-party native dependencies.

Exports:
- `clear(ops, rgba) -> Array[UInt32]` (opcode 1)
- `rect(ops, rgba, xMilli, yMilli, wMilli, hMilli) -> Array[UInt32]` (opcode 2)
- `roundedRect(ops, rgba, xMilli, yMilli, wMilli, hMilli, radiusMilli) -> Array[UInt32]` (opcode 3)
- `circle(ops, rgba, cxMilli, cyMilli, radiusMilli) -> Array[UInt32]` (opcode 4)
- `line(ops, rgba, x1Milli, y1Milli, x2Milli, y2Milli, strokeWidthMilli) -> Array[UInt32]` (opcode 5)
- `arc(ops, rgba, cxMilli, cyMilli, radiusMilli, startDegMilli, sweepDegMilli, strokeWidthMilli) -> Array[UInt32]` (opcode 6)

## Invariants

- All coordinates and dimensions are fixed-point milli-points (`Int32` signed via two's complement, `UInt32` unsigned for radii/widths/colors).
- Packed RGBA matches [[Std Mobile Theme]] (red in low byte, alpha in high byte).
- Zero allocations during platform `drawRect` / `onDraw`: both hosts execute the flat `uint32_t` / `int[]` display list directly.

## Resolved Grill Log

- **Q:** Why a flat `uint32_t` display list instead of one stream instruction per shape? **A:** A single `DRAW` (125) commit atomically swaps the canvas's command buffer and triggers exactly one `setNeedsDisplay` / `invalidate()`, eliminating partial-frame flicker and minimizing JNI crossings on Android.

## Referenced by

[[src/Std/_MOC]] · [[Std Mobile Stream]] · [[iOS Host Adapter]] · [[UsesMobileCanvas Fixture]]
