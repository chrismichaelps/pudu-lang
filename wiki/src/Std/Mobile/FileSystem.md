# Std.Mobile.FileSystem

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/FileSystem.pudu`
- Layer: Mobile Sandboxed Storage (depends on `Std.Fs`, `Std.Io`, `Std.Path`, `Std.Mobile.Stream`)

## Purpose

Provides sandbox-rooted file access for iOS (`NSDocumentDirectory`, `NSCachesDirectory`, `NSTemporaryDirectory`) and Android (`getFilesDir`, `getCacheDir`, `tmp`) over `Stream.dirs` (`DIRS = 129`) / `View.Dirs`, with path-traversal protection and atomic writes.

## Grill Log

- **Q:** How are path traversal attempts (`../secret`) blocked?
  **A:** Resolved. `resolve` rejects absolute paths and any `..` segment before joining onto the sandbox root, returning `Err(Fs.OutsideBase(relativePath))`.

## Referenced by

[[src/Std/_MOC]]
