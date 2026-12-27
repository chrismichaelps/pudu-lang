---
type: module
path: "@root/lib/Std/Http/Server/Intake.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, server, body]
aliases: [Std Http Server Intake]
---
# Std Http Server Intake
## Purpose
Read a request body from its connection as the route asks for it: in pieces, with the body's own framing, a limit, and
a time limit that a slow client cannot exceed by sending slowly.
## Interface
`Terms` gives the body limit, the read time and whether the client waits for permission to send. `Framing` is `Counted`
or `Chunked`. `Intake` holds the body's `Http.Arriving` reader, a turn lock and the state cell. `begin(connection, framing,
length, arrived, terms)` starts reading. `gathered` reads the whole body, `behind` gives the bytes after it, and `finish`
ends the reading. `linger` holds a connection open briefly for an answer. `explained` gives the status and words for a
body that did not arrive.
## Governance and algorithm
The intake is a state machine. Its phases are `Counting` for a body with a known length, `Sizing`, `Filling`, `Closing`,
`Trailing`, `Over` and `Lost`. Each read steps through the held bytes, and asks the connection for more only when the
held bytes cannot yet give anything.

**A body is never read past its limit.** A counted body is refused when its length would pass the limit, and a chunk
is refused when its size would. The refusal is `TooLarge` with the limit.

**A chunked body is read by its framing.** Each chunk size line is read as hexadecimal, at most fifteen digits, with an
extension after a semicolon ignored. Each chunk's content is followed by a line break, and a chunk that is longer than its
size is `Misframed`. A zero size begins the trailers, which are read and not kept, up to an empty line. The trailers are
bounded together: all the lines after the last chunk total at most 8192 bytes (phase `Trailing(left)` counts the bytes
left), and a trailer section that never ends is refused.

**A slow client has a budget that grows with what it sends.** The time allowed is the read time, plus one second for each
1024 bytes received. Time spent waiting for bytes counts against the budget. A client that exhausts it is `TooSlow`, and
the body's status is 408.

**A waiting client is told to continue.** When the client asked to be told before sending and no body bytes have arrived,
the intake sends the continue response once before it waits.

**An error ends the body for good.** Any refusal is stored as the body's final state, so later reads of the same body
answer the same refusal and nothing reads the connection again.

**Reads are serialised.** A turn lock lets only one reader step the body at a time, and a reader that arrives after the body
has been answered is told the request has been answered.

**The connection is lingered on after the answer.** `linger` keeps the connection for up to two seconds so that the client
can read an answer sent before it finished sending. It stops when the client closes or sends nothing more.

## Grill Log
- **Q:** Give a slow client a fixed read time? **A:** No. The budget grows by one second per 1024 bytes received, so a
  client that keeps sending at a reasonable rate is not cut off, while one that stalls is.
- **Q:** Keep reading after a refusal? **A:** No. A refusal ends the body, and its state is kept so later reads repeat it.
- **Q:** Close the connection at once after an answer? **A:** No. The connection lingers briefly, so an answer already on its
  way is not discarded.
- **Q:** Keep trailer lines? **A:** No. Trailers are read to the empty line and not kept.
- **Q:** Is each trailer line bounded, or all of them? **A:** All of them together. _Rationale:_ the time a client is given grows with the body, so after a large one short lines could arrive for hours. _Rejected:_ a bound for each line.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Arrival]] · [[Std Http Server Upload]] · [[Std Http Server Route]] · [[Std Net]] · [[Std Sync]]
