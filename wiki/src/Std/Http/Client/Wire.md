---
type: module
path: "@root/lib/Std/Http/Client/Wire.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, client, transport]
aliases: [Std Http Client Wire]
---
# Std Http Client Wire
## Purpose
Give the client one transport interface whichever scheme carries the request, so that reading and writing do not
depend on whether the connection is secured.
## Interface
`Wire` is a record of four functions: `send(bytes, within)`, `receive(within)`, `quiet()` and `close()`.
`WireError` names `Late` and `Broken(why)`. `open(scheme, host, port, millis)` opens a wire for a scheme.
## Governance and algorithm
The scheme chooses the opener from a fixed table: `http` opens a plain connection through the network module,
and `https` opens a secured connection through the TLS module. Any other scheme answers `Broken` before anything
is opened. A caller cannot ask for a secured address and receive a plain connection, because the scheme is read
from the URL.

**Each operation takes its own time limit.** `send`, `receive` and the connect step each receive the milliseconds
they may take, so the caller decides the budget and the wire does not keep a timer of its own.

**Reads ask for at most 64 KiB.** Each receive asks for one chunk of that size, which bounds what is held per read.

**A timed-out operation is `Late`, and any other failure is `Broken`.** Both transports' timeout errors map to
`Late`, which the answer reader uses to end the request on the deadline. Every other failure carries its text.

**Quiet means nothing is waiting.** `quiet` checks, without waiting, whether the connection has bytes to read. The
pool uses it to find a kept connection that the far end has written to or closed.

**Closing is bounded.** A secured connection is closed with a one-second limit for its close notification. A plain
connection is closed directly. The result of closing is ignored, since the connection is discarded either way.

## Grill Log
- **Q:** Choose the transport from a setting rather than the URL? **A:** No. The scheme in the URL alone chooses
  it, so verification cannot be bypassed by a setting.
- **Q:** Give the transport its own timer? **A:** No. Each operation takes the milliseconds its caller computed
  from the request's deadline.
- **Q:** Treat a timeout as a broken connection? **A:** No. A timeout is `Late`, which the request reports as a
  deadline and not as a failure of the connection.
- **Q:** Wait for the secured close notification without a limit? **A:** No. The close waits at most one second.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Client]] · [[Std Http Client Answer]] · [[Std Http Client Pool]] · [[Std Net]] · [[Std Tls]]
