---
type: module
path: "@root/test-fixtures/stdlib/UsesMultipart.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Multipart]
---

# Uses Multipart

## Purpose and interface

What reading an uploaded form promises.

The claim that matters is that the name a sender gave a file never becomes a path. A file uploaded as `../../etc/passwd` has that as its name, and a program that joins it to a directory has been told where to write by whoever sent it.

Imports:

- `import Std.Bytes as ByteSeq`
- `import Std.Http.Multipart {BoundaryMissing, Empty, NoBoundary, NotAName, TooManyParts}`
- `import Std.Http.Multipart as Multipart`
- `import Std.Option as Option`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** The separator a request names, however it was written.

## Referenced by

[[Std Bytes]] · [[Std Http Multipart]] · [[Std Option]] · [[Std Result]]
