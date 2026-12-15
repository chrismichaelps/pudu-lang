# Std.Mobile.Database

- Mirror: `packages/pudu/v0.1/lib/Std/Mobile/Database.pudu`
- Layer: Mobile Persistence (depends on `Std.Db.Sqlite`, `Std.Fs`, `Std.Mobile.FileSystem`)

## Purpose

Opens and manages sandboxed local SQLite databases inside the mobile application's `Documents` or `Cache` directory with WAL journaling enabled by default and automatic cleanup of `-wal` / `-shm` sidecar files on removal.

## Grill Log

- **Q:** Why wrap `Std.Db.Sqlite` instead of adding custom SQLite host opcodes?
  **A:** Resolved. Pudu's native runtime already embeds SQLite via `Std.Db.Sqlite`; layering `Std.Mobile.Database` on `Std.Mobile.FileSystem` enforces sandbox root confinement without duplicating database bindings across hosts.

## Referenced by

[[src/Std/_MOC]]
