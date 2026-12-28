---
type: module
path: "@root/lib/Std/Http/Server/Deliver.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, streaming]
aliases: [Std Http Server Deliver]
---
# Std Http Server Deliver
## Purpose
Send an answer down a connection: its head, the framing of its body, and the writing of a body that
is produced while it is sent.
## Interface
`deliver(connection, answer, after, terms) -> Bool` sends one answer and says whether the connection
may carry another request. `Terms` holds what the request and the server say: whether the request asked
for the head alone, whether the client reads chunks, whether the connection may be kept, the write budget
in milliseconds, and a `stopping` check. `writable(answer)` gives the answer that is sent: the answer itself, or a 500
with the reason when the answer cannot be written. `payloadOf(answer)` gives the bytes a finished answer sends, empty for
a 205. `contained(action)` runs a producer or carrier and answers what it answered, or why it stopped, so that a failure
inside it is reported as a result and not raised into the connection.
## Governance and algorithm
The server states the framing of every answer. `FramingKind` has four kinds, Absent, Counted, Chunked and
UntilClose, and a table keyed by that kind, `FRAMINGS`, makes the framing for a stated length. Each framing
says what the head carries, what is written around each part and after the last, the length it may not pass,
whether a body is carried and whether the connection can be reused.

One place states `Content-Length`, `Transfer-Encoding` and `Connection`. A handler's own values for these three
are dropped, and the head is built once from the framing and the connection choice. A status of 1xx, 204 or 304
has no body and no framing. A body with no stream is counted by its payload, and a 205 sends none. A stream
with a stated `Content-Length` is counted by that length. A stream without one is chunked when the client
reads chunks, and otherwise framed as UntilClose, which ends the body by closing the connection.

A 1.0 client has no chunks, so its body is ended by closing, and that answer does not keep the connection.
A `HEAD` request, a 1xx, a 204 and a 304 run no producer. The head is sent first, and the producer runs after
the head is sent. A produced body is not written with the head.

A producer that fails, or whose length differs from the stated one, leaves the body without its end and
closes the connection. A failure writes one line to standard error, `http: a body was cut short` with the
reason, unless the server is already stopping. A length that differs writes `http: a body was shorter than its
stated length`. A chunk that would pass the stated length is refused with an overrun, and the producer
receives that refusal as an error.

`Carried` needs status 101. Any other status with a carrier is answered 500 with a plain text reason, and the
handler's own answer is not sent. A 101 carries the connection to the carrier after the head, and the connection
is not kept afterwards. The carrier reads through `Net.awaitWithin` and `Net.receive`, so a quiet connection
stays open while the carrier waits.

A header value that holds a line break, or a stream with a `Content-Length` that does not read as a
non-negative number, is replaced by a 500 answer. The replacement is chosen by `writable`, so the answer
that is written is always the one whose framing was stated.

## Grill Log
- **Q:** Let the handler state the framing? **A:** No. _Rationale:_ a handler that leaves out the length makes
  the client read until the connection closes, and a handler that states a wrong one makes the client read
  past the body. One place writes the three header values, so an answer cannot disagree with its own body.
  _Rejected:_ passing the handler's headers through unchanged.
- **Q:** Terminate a body that failed or came up short? **A:** No. _Rationale:_ the terminator is what tells
  the client the body is whole. A cut body with no terminator is one the client can tell is not whole, and
  a terminator written after a failure would make it look complete. The connection is closed after the cut.
- **Q:** Run the producer after the steps have returned? **A:** Yes. _Rationale:_ the steps around a handler
  are the ones that see its status and headers, and they must finish before the head goes out. Running the
  producer after them means `Guard.timeout` and `Guard.boundedConcurrency` cover choosing the answer and not
  writing its body. A body that takes long to write is bounded by the write budget in `Terms`, not by the
  step timeout. See [[Std Http Server Guard]].
## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Flow]] · [[Std Http Server Talk]] · [[Std Http]] · [[Std Net]]
