# Std.Mobile.MediaLibrary

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/MediaLibrary.pudu`
- Layer: Mobile Media Services (depends on `Std.Mobile.Stream`)

## Purpose

Saves local image or video files into the platform Photos / MediaStore gallery over `SAVE_TO_LIBRARY = 171` / `View.SavedToLibrary`.

## Factory Dispatch

`KIND_CODE` (`Map[Kind, UInt32]`) maps `Image` (`1u32`) and `Video` (`2u32`) to wire codes.

## Grill Log

- **Q:** Does saving an image or video report failure when permission is denied or the file is missing?
  **A:** Resolved. Both hosts deliver `View.SavedToLibrary(reported, false)` when the file cannot be read or gallery permission is denied.

## Referenced by

[[src/Std/_MOC]]
