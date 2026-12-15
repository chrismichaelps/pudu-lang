# Std.Mobile.Gradient

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Gradient.pudu`
- Layer: Mobile Native Surfaces (depends on `Std.Mobile.Stream`)

## Purpose

Applies GPU-composited linear gradient layers (`CAGradientLayer` on iOS, `GradientDrawable` on Android) over `GRADIENT = 160`.

## Factory Dispatch

`DIRECTION_COORDS` (`Map[Direction, Array[UInt32]]`) maps each `Direction` variant to `[startX, startY, endX, endY]` in permille (`0..1000`).

## Grill Log

- **Q:** How are colors encoded?
  **A:** Resolved. Packed `0xRRGGBBAA` `UInt32` words matching `Stream.box` and `Stream.imageTint`.

## Referenced by

[[src/Std/_MOC]]
