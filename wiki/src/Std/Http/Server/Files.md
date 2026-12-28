---
type: module
path: "@root/lib/Std/Http/Server/Files.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, server, files]
aliases: [Std Http Server Files]
---
# Std Http Server Files
## Purpose
Answer requests with files from disk: whole or in the parts a request asks for, read in chunks and never held
whole in memory, with the caching headers and preconditions a client can rely on.
## Interface
`send(request, path)` answers a file. `download(request, path, name)` answers a file the client saves under a name.
`within(folder, name)` builds a route handler that serves the file a captured path names inside a folder. A path that
is not a readable file answers 404 with the text `not found`.
## Governance and algorithm
A file's version is its size and its last-modified time, so its entity tag changes whenever either changes.
`send` reads the request's conditions first. A `NotModified` verdict answers 304 with the version headers and no body,
and a `Failed` verdict answers 412. A proceeding request is served by its ranges, and the answer carries
`Accept-Ranges: bytes`.

**Bytes are sent as they are read.** The body is written through the flow module, and each read takes at most 64 KiB,
so one chunk is held at a time whatever the file's size. The `Content-Length` is stated from the sum of the parts.

**A range is honoured only for a GET of the version the client holds.** A range on any other method, or whose
`If-Range` does not stand, is served as the whole file with 200. A single part answers 206 with its `Content-Range`. Several
parts answer 206 as a `multipart/byteranges` body, with each part headed by its type and range, between boundaries
that are sixteen random bytes written as hexadecimal. A request with no part in the file answers 416 with the file's size
in `Content-Range`.

**The media type comes from the extension.** A file with an extension has its media type from the mime table, and a
file without one is `application/octet-stream`.

**A path from a request stays inside its folder.** `within` takes the captured segment, decodes it, and refuses one that is
empty, contains a NUL character, or starts with `/`. The path is then resolved inside the folder, and a path that leaves
the folder answers 404.

**A download is named in a safe header.** `download` sends the file with a `Content-Disposition` of `attachment`. The plain
file name keeps only printable ASCII, with quote and backslash replaced, and the full name is given percent-encoded as
UTF-8 in the extended parameter.

**A file that changes while it is sent ends the body.** If a file becomes shorter during a send, the body stops with the reason
"the file became shorter while it was sent".

## Grill Log
- **Q:** Read a file whole before sending it? **A:** No. It is read 64 KiB at a time.
- **Q:** Serve a range for a version the client does not hold? **A:** No. The whole file is sent instead.
- **Q:** Serve a range on a method other than GET? **A:** No. Such a request receives the whole file.
- **Q:** Take a path from a request as it is? **A:** No. A captured path is resolved inside its folder first, and a path
  that leaves the folder is a 404.
- **Q:** Put the raw file name in the download header? **A:** No. The name is reduced to printable ASCII for the plain
  parameter, and the full name is sent encoded.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Server]] · [[Std Http Server Flow]] · [[Std Http Server Route]] · [[Std Http Range]] · [[Std Http Precondition]] · [[Std Mime]] · [[Std Fs]]
