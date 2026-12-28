---
type: module
path: "@root/lib/Std/Http/Server/Arrival.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, server, parsing]
aliases: [Std Http Server Arrival]
---
# Std Http Server Arrival
## Purpose
Turn the bytes a connection carries into a request: read the head, decide the framing of the body, and either
attach the body to the request or leave it to the route that reads it while it arrives.
## Interface
`Bounds` gives the most bytes a head may hold, the most a body may hold, and how long a client has to send. `Arrival`
holds the request, whether the connection is kept open, the bytes that arrived behind the request, and the body reader
when one is left open. `Refusal` holds the response for a request that could not be read and whether the client may
still be sending it. `read(connection, bounds, receivers, arrived, idleMillis, peer)` reads one request.
## Governance and algorithm
The head is read up to its blank line, within the head bound and the read time. Bytes after the blank line stay
in `after` for the next request on the connection. The head is parsed with its version, and the version decides
whether the connection stays open unless the client says otherwise.

**A refusal is a response, not a failure.** A head that cannot be read, is not text, or does not parse is answered
with a 400 that carries the reason. A client that sent a malformed message is handled correctly by saying so.

**Framing is read from the headers, and conflicting framing is refused.** `Safe.framing` gives the declared length and
whether the body is chunked. A chunked body is accepted only when its only transfer coding is `chunked`; any other
coding is answered 501.

**A declared length above the limit is refused before the body is read.** The limit is the route's own limit when the
route names one, and the server's body bound otherwise. The refusal is answered as 413 and the client is still
treated as sending.

**A counted body that has already arrived is attached in place.** When the whole body is in the bytes that came behind
the head, it is cut from them and attached, and the rest stays for the next request.

**Otherwise the body is read by an intake.** The intake reads the body while the route runs when the route asks for it,
and otherwise reads the whole body before the request is passed on. A body that arrives whole is attached as text when
it is UTF-8, and as its exact bytes with an empty text otherwise.

**A client that waits for permission to send is told.** A request with `Expect: 100-continue` causes the intake to send
the continue response before it reads the body.

## Grill Log
- **Q:** Answer a malformed head with no response? **A:** No. A 400 is sent with the reason, so the client learns why.
- **Q:** Read a body larger than the limit before refusing it? **A:** No. The declared length is compared with the
  limit first, and the body is not read.
- **Q:** Attach a binary body as text? **A:** No. A body that is not UTF-8 is attached as its exact bytes, and its text is
  empty.
- **Q:** Accept a transfer coding other than chunked? **A:** No. Any other coding is answered 501.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Intake]] · [[Std Http Server Route]] · [[Std Http Safe]] · [[Std Http Message]] · [[Std Net]]
