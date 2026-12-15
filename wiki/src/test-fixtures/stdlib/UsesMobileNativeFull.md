# UsesMobileNativeFull

- Mirror: `test-fixtures/stdlib/UsesMobileNativeFull.pudu`

## Purpose

End-to-end verification fixture for the complete iOS/Android mobile native surface (opcodes `157`–`180`, events `78`–`92`): `Sensors`, `Scan`, `Push`, `Gradient`, `Scroll`, `Map`, `Media.seek`/`volume`, `AuthSession`, `FileSystem`, `Application`, `ScreenCapture`, `Cellular`, `SystemUi`, `Splash`, `AppleAuth`, `MediaLibrary`, `Database`, `ImageManipulator`, `VideoThumbnail`, `Geocoding`, `BackgroundTask`, `Intent`, and `Clipboard`. Returns `49` when every assertion passes.

## Grill Log

- **Q:** Does this fixture verify both wire encoding and runtime semantics across all opcodes `157`–`171` and events `78`–`85`?
  **A:** Resolved. Every opcode word, event decode, RFC 7636 PKCE vector, sandboxed atomic filesystem round-trip, and sandboxed SQLite URI check is asserted and counted into the exit code (`34`).

## Referenced by

[[Test Fixtures Map]]
