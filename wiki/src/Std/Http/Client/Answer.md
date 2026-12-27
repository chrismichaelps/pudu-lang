---
type: module
path: "@root/lib/Std/Http/Client/Answer.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, client, framing]
aliases: [Std Http Client Answer]
---
# Std Http Client Answer
## Purpose
Read one HTTP response from a wire: its head, then a body whose end the response's own framing states, with
the body bounded by the caller's limit.
## Interface
`read(wire, method, limit, expires)` answers an `Answer`, which is the parsed response with its body and a
`reusable` flag that says whether the wire can carry another request. `AnswerError` names `Silent`, `Late`,
`Broken(why)`, `Oversized` and `Unreadable(why)`.
## Governance and algorithm
The reader holds only what has arrived and not yet been taken. It takes bytes up to a marker and keeps the rest,
so a body is read exactly to its stated end and bytes that belong to a following response stay in the buffer.

**The head is the first answer that is not informational.** Responses with a status below 200 are read and
discarded, up to sixteen of them, except status 101, which switches protocol and ends the search. The head may
hold at most 128 KiB.

**Framing decides where the body ends.** `Message.framingOf` reads the head and the method. A response to a
request whose method has no body ends with its head, a length states its end, chunked coding states its end
through a zero-size chunk, and a response with none of these reads until the connection closes. Two
`Content-Length` values that differ are refused, and a length that is not a number is refused on a response that
closes its connection.

**A declared length is refused before it is read.** A length above the caller's limit answers `Oversized` without
reading any body byte. A chunked body is summed as it is read, and the sum is checked after each chunk.

**Chunked bodies are decoded before they are returned.** Each chunk size is read as hexadecimal, at most eight
digits, with any extension after a semicolon ignored. Each chunk must end with a line break. Trailer lines are
read to an empty line, and each must contain a colon.

**A connection can be reused only when the response allows it.** `reusable` is false for an until-close body, for
status 101, for a `Connection: close` header, and for any response that left bytes unread. An HTTP/1.1 response
or one that says `keep-alive` may keep its connection otherwise.

**The body is returned both as bytes and as text.** The bytes are exact. The text is the UTF-8 decoding of those
bytes, and is empty when they are not valid UTF-8.

**One deadline bounds every read.** Each read is given the time that remains until the request's expiry, and a read
that finds the deadline spent answers `Late`. A wire that closes before its first byte answers `Silent`, which is
how a kept connection that the far end let go of is recognised; a wire that closes after its first byte answers
`Broken`.

## Grill Log
- **Q:** Return the first informational response as the answer? **A:** No. Informational responses are skipped,
  except the protocol switch, which ends the search.
- **Q:** Accept two `Content-Length` values that differ? **A:** No. Two lengths would let one answer be read as two.
- **Q:** Read the body before comparing its length with the limit? **A:** No. A declared length above the limit is
  refused before any body byte is read.
- **Q:** Return chunk sizes and delimiters in the body? **A:** No. Chunked coding is decoded first, so the body is
  the content the sender stated.
- **Q:** Reuse a connection after a response that left bytes unread? **A:** No. Such a connection is not reusable.
- **Q:** Report a connection that closed before any byte as a broken response? **A:** No. It is `Silent`, because
  the request may be sent again on a fresh connection.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Client]] · [[Std Http Client Wire]] · [[Std Http Client Pool]] · [[Std Http Message]] · [[Std Bytes]]
