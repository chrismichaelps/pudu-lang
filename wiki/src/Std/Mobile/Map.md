# Std.Mobile.Map

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Map.pudu`
- Layer: Mobile Native Surfaces (depends on `Std.Mobile.Stream`)

## Purpose

Configures a native map viewport (`MKMapView` on iOS, native map surface on Android) using deterministic microdegree coordinates (`1e-6` degree units) over `MAP_REGION = 162`.

## Wire Contract

- Instruction: `MAP_REGION = 162` (`node`, `latMicro`, `lonMicro`, `latDeltaMicro`, `lonDeltaMicro`, `flags`: bit 0 = `showsUser`).

## Grill Log

- **Q:** Why microdegrees (`Int32`) instead of floating-point coordinates on the wire?
  **A:** Resolved. `Int32` microdegrees give ~11 cm precision across `[-180e6, +180e6]` with zero float serialization drift and match the word-aligned stream format.

## Referenced by

[[src/Std/_MOC]]
