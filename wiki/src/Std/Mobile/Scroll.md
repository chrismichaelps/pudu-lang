# Std.Mobile.Scroll

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Scroll.pudu`
- Layer: Mobile Native Surfaces (depends on `Std.Mobile.Stream`)

## Purpose

Configures native scroll container behavior (paging snap, indicator visibility, overscroll bounce) over `SCROLL_CONFIG = 161`.

## Wire Contract

- Instruction: `SCROLL_CONFIG = 161` (`node: UInt32`, `flags: UInt32`).
- Bits: `0 = paging`, `1 = hideIndicators`, `2 = noBounce`.

## Grill Log

- **Q:** Should `Config` have a single `flagsOf` bitmask encoder?
  **A:** Resolved. `flagsOf(Config)` cleanly encodes the 3 boolean flags into a single `UInt32` word.

## Referenced by

[[src/Std/_MOC]]
