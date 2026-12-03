# UsesMobileNativeFull

- Mirror: `test-fixtures/stdlib/UsesMobileNativeFull.pudu`

## Purpose

End-to-end verification fixture for the complete iOS/Android mobile native surface: `Sensors` (`157`/`78`), `Scan` (`158`/`79`), `Push` (`159`/`80`), `Gradient` (`160`), `Scroll` (`161`), `Map` (`162`), `Media.seek` (`163`) / `Media.volume` (`164`), `AuthSession` (RFC 7636 Appendix B S256 vector, URL builder, callback verification), `FileSystem` (atomic round-trip & traversal rejection), `Application` (`165`/`81`), `ScreenCapture` (`166`/`82`), `Cellular` (`167`/`83`), `SystemUi` (`168`), `Splash` (`169`), `AppleAuth` (`170`/`84`), `MediaLibrary` (`171`/`85`), and `Database` (sandboxed SQLite URI & traversal rejection). Returns `34` when every assertion passes.

## Grill Log

- **Q:** Does this fixture verify both wire encoding and runtime semantics across all opcodes `157`–`171` and events `78`–`85`?
  **A:** Resolved. Every opcode word, event decode, RFC 7636 PKCE vector, sandboxed atomic filesystem round-trip, and sandboxed SQLite URI check is asserted and counted into the exit code (`34`).
