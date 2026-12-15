# Std.Mobile.Clipboard

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Clipboard.pudu`
- Layer: Mobile System Services (depends on `Std.Mobile.Stream`)

## Purpose

Inspects clipboard content types (`hasText`, `hasUrl`, `hasImage`), reads clipboard images to a temporary PNG file, and copies local image files to the system clipboard over `CLIP_QUERY = 179`, `CLIP_SET_IMAGE = 180`, and `View.ClipState = 92`.

## Grill Log

- **Q:** Why separate `inspect` (`readImage = false`) from `readImage` (`readImage = true`)?
  **A:** Resolved. On iOS 16+, checking `hasStrings`/`hasURLs`/`hasImages` avoids triggering the paste permission banner until the user explicitly requests image content.

## Referenced by

[[src/Std/_MOC]]
