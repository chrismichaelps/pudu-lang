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
file read in pieces.
## Interface
`body(code, mediaType, producer)` answers with a produced body. `events(producer)` answers with a
text/event-stream list, and `Emitting` writes it through `say`, `emit` and `pause`. `file(path)` answers
with a file. `written(sink, chunk)` writes bytes to a sink, and `explain(problem)` says why bytes were not
taken, as a sentence.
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

`file` opens the path and reads it 64 KiB at a time, so the file is not held in memory. Its length is stated
in a `Content-Length` header, and its media type comes from its extension through [[Std Mime]], with
`application/octet-stream` when there is none. A path that is not a readable file answers 404 with the text
`not found`. The path is taken as given, so a path that came from a request must first go through
`Std.Fs.resolveInside`, which keeps it inside its directory. Ranges are not served: a `Range` request gets the
whole file.

## Grill Log
- **Q:** Read a file whole before sending it? **A:** No. _Rationale:_ the file is read 64 KiB at a time, and
  only that much is held at once. The file is never held whole.
- **Q:** Check the path inside `file`? **A:** No. The path is taken as given. A path that came from a request
  goes through `Std.Fs.resolveInside` first, which keeps it inside its directory.
- **Q:** Serve byte ranges? **A:** No. A range request is answered with the whole file.
## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Deliver]] · [[Std Http Server Talk]] · [[Std Http Server Reply]] · [[Std Http Sse]]
