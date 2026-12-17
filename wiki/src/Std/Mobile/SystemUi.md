# Std.Mobile.SystemUi

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/SystemUi.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Configures the native root window background color and Android system navigation bar color & button icon contrast (`Auto`, `Light`, `Dark`) over `SYSTEM_UI = 168`.

## Factory Dispatch

`BAR_STYLE_CODE` (`Map[BarStyle, UInt32]`) maps `BarStyle` variants to wire codes.

## Grill Log

- **Q:** What happens when `rootBgRgba` or `navBarRgba` is `0u32`?
  **A:** Resolved. `0u32` leaves that surface's color unchanged so callers can update only the root background or only the navigation bar.

## Referenced by

[[src/Std/_MOC]]
