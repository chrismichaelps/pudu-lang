# Std.Mobile.ImageManipulator

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/ImageManipulator.pudu`
- Layer: Mobile Media Services (depends on `Std.Mobile.Stream`)

## Purpose

Performs on-device image resizing, rotation, flipping, and JPEG/PNG compression over `IMAGE_EDIT = 172` / `View.ImageEdited`.

## Factory Dispatch

`FORMAT_FLAG` (`Map[Format, UInt32]`) maps `Jpeg` (`0u32`) and `Png` (`4u32`) into the `flags` bitmask (`bit 0 = flipHorizontal`, `bit 1 = flipVertical`, `bit 2 = png`).

## Grill Log

- **Q:** What happens when `width` or `height` is `0u32`?
  **A:** Resolved. `0u32` preserves the original dimension (or scales proportionally when the other axis is non-zero).

## Referenced by

[[src/Std/_MOC]]
