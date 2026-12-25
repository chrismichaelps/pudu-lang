---
type: module
path: "@root/lib/Std/Http/WebSocket.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, websocket, security]
aliases: [Std Http WebSocket]
---
# Std Http WebSocket

## Purpose

Hardened RFC 6455 WebSocket handshake validation and binary frame codec, defending against CSWSH (CVE-2026-22689), HTTP/WebSocket smuggling, micro-fragment OOM (CVE-2026-48779), and length-limit bypasses (CVE-2026-54490).

Also exported: `DEFAULT_MAX_PAYLOAD` (1 MiB), `DEFAULT_MAX_FRAGMENTS`, `Opcode`, `applyMask` and `isValidCloseCode`.

## Interface

- `acceptKey(clientKey: Str) -> Result[Str, WsError]` — validates 16-byte Base64 `Sec-WebSocket-Key` and computes `Sec-WebSocket-Accept` (SHA-1 + Base64).
- `validateHandshake(headers: &Array[(Str, Str)], allowedOrigins: &Array[Str]) -> Result[Str, WsError]` — enforces `Upgrade: websocket`, token-exact `Connection: Upgrade`, single `Sec-WebSocket-Version: 13`, single `Sec-WebSocket-Key`, explicit `Origin` allowlist, and rejects `Transfer-Encoding`, non-zero `Content-Length`, and duplicate `Origin`/`Sec-WebSocket-Key` smuggling.
- `encodeFrame`, `decodeFrame(raw: &Bytes, requireMask: Bool, maxPayloadBytes: Int)` — enforces RSV=0, masking direction, minimal length encoding, control-frame <= 125 & FIN=1, close-code wire validity, UTF-8 on text frames, and pre-allocation payload size cap.
- `reassemble(frames: &Array[Frame], maxMessageBytes: Int, maxFragments: Int)` — caps fragment count and total message size.

## Resolved Grill Log

- **Q:** Require explicit `allowedOrigins` on `validateHandshake`? **A:** Yes; empty allowlist rejects all origins rather than silently allowing cross-site WebSocket hijacking.

## Grill Log

- **Q:** Why is there a limit on fragments as well as payload size?
  **A:** A stream of tiny fragments can exhaust memory even when each is small, so the fragment count is capped separately.
- **Q:** Is the upgrade request validated?
  **A:** Yes. The handshake is checked against cross-site WebSocket hijacking before the connection is accepted.
- **Q:** Mask a payload with a key that is not four bytes? **A:** No; the payload is answered as given. A four-byte key is combined through `bytesXor`, so the payload is copied once rather than once per eight bytes. (2026-12-25, refs #1365).

## Referenced by

[[src/Std/_MOC]] · [[Std Http]] · [[architecture/STDLIB]]
