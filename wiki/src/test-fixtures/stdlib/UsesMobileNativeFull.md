# UsesMobileNativeFull

- Mirror: `test-fixtures/stdlib/UsesMobileNativeFull.pudu`

## Purpose

End-to-end verification fixture for the full iOS/Android mobile native surface: `Sensors` (`157`/`78`), `Scan` (`158`/`79`), `Push` (`159`/`80`), `Gradient` (`160`), `Scroll` (`161`), `Map` (`162`), `Media.seek` (`163`) / `Media.volume` (`164`), `AuthSession` (RFC 7636 Appendix B S256 vector, URL builder, callback state/error verification), and `FileSystem` (`parseDirs`, traversal rejection, atomic round-trip). Returns `20` when every assertion passes.

## Grill Log

- **Q:** Does this fixture verify both wire encoding and runtime semantics?
  **A:** Resolved. Every opcode word (`157`–`164`), event decode (`78`–`80`), RFC 7636 PKCE vector, and sandboxed atomic filesystem round-trip is asserted and counted into the exit code (`20`).
