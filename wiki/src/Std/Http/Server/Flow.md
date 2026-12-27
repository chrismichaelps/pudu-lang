---
type: module
path: "@root/lib/Std/Http/Server/Flow.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, streaming]
aliases: [Std Http Server Flow]
---
# Std Http Server Flow
## Purpose
Answers whose body is written while it is sent: a body from a producer, a list of server-sent events, and a
report of how the sending of a body ended.
## Interface
`body(code, mediaType, producer)` answers with a produced body. `events(producer)` answers with a
text/event-stream list, and `Emitting` writes it through `say`, `emit` and `pause`. `written(sink, chunk)` writes
bytes to a sink, and `explain(problem)` says why bytes were not taken, as a sentence. `reporting(answer, report)`
answers the same answer with its body counted: `report` receives an `Ending`, which is `Completed(bytes)` when the
producer returned or `Interrupted(bytes, reason)` when it stopped.
## Governance and algorithm
A handler returns one of these like any other answer, so the steps around it see its status and its headers.
The body starts once those steps have all returned, which is the rule [[Std Http Server Deliver]] enforces.

`body` gives a `Produced` stream with the status and media type it is given. A producer that answers `Err`,
or writes a length other than one stated with a `Content-Length` header, leaves the body without its end.

`events` writes each event as the server-sent format requires. `say` writes one event whose data is the text,
and `emit` writes one with its name, identity and retry time. `pause` waits the stated milliseconds in slices
of 250 ms, checks the server's stopping flag in each slice, and writes a comment, `:`, every 15 s, so that
a proxy does not close a quiet list and a client that has left is found. A list ends when the server stops
or the client leaves: each write then answers an error, and the producer returns it. The answer carries
`Cache-Control: no-cache` and `X-Accel-Buffering: no`.

`reporting` wraps the producer so that every byte it writes is counted as the connection takes it. The count
is what the connection accepted, not what the producer asked to write, and the report is made once, after the
producer returns, whichever way it ends. An answer whose body is not a producer is returned unchanged.

Files are not answered here. A file is read in chunks and answered by [[Std Http Server Files]], which uses this
module's `body` for the bytes it sends.

## Grill Log
- **Q:** Count what the producer asked to write, or what the connection took? **A:** What the connection took.
  The count is taken after the write succeeds, so a write that failed is not counted.
- **Q:** Report the ending only when the producer succeeds? **A:** No. The report is made whichever way the
  producer ends, so a cut body is reported as interrupted with the bytes it did send.
- **Q:** Keep the file answer in this module? **A:** No. Files are answered by [[Std Http Server Files]], which
  owns ranges, preconditions and the media type, and reads the file in chunks.
## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Deliver]] · [[Std Http Server Talk]] · [[Std Http Server Files]] · [[Std Http Sse]]
