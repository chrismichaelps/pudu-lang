# Std.Mobile.VideoThumbnail

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/VideoThumbnail.pudu`
- Layer: Mobile Media Services (depends on `Std.Mobile.Stream`)

## Purpose

Extracts a still JPEG thumbnail frame from a local or remote video at a specified timestamp in milliseconds (`AVAssetImageGenerator` on iOS, `MediaMetadataRetriever` on Android) over `VIDEO_THUMB = 173` / `View.ThumbnailReady`.

## Grill Log

- **Q:** What happens when `quality` is omitted or out of range?
  **A:** Resolved. `0u32` defaults to `80u32` and values above `100u32` clamp to `100u32`.

## Referenced by

[[src/Std/_MOC]]
