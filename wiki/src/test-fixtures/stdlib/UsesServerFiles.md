---
type: module
path: "@root/test-fixtures/stdlib/UsesServerFiles.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, http, server]
aliases: [Uses Server Files]
---

# Uses Server Files

## Purpose and interface

What files, ranges, forms, forwarding headers and file endings promise, checked against a real server over the loopback address
and against the functions that read the headers directly.

The fixture serves a folder holding a one megabyte file. Its routes take an `Endings` cell, through which bodies report how they
ended to the flow module.

The checks are grouped by what they prove:

- Ranges: single spans, several spans, suffixes, spans clipped to the body, a span past the end, and malformed or unknown-unit
  headers each give the stated answer. A header whose parts add up to more than the body is served whole.
- Forms: a multipart form read in pieces of several sizes gives the same fields and files as a form read whole, and a file name
  with a semicolon keeps its semicolon.
- Forwarding: a forwarding header is believed only from a trusted network, and the client address is the nearest untrusted hop.
- Downloads: a file is served whole with its `Accept-Ranges` and `Last-Modified` headers, and a cut download continues from the
  byte it stopped at when its `If-Range` still names the file's version.
- Uploads: a body sent with a length, and one sent chunked, are each kept on disk byte for byte, and the kept file is read back. A chunked body whose trailer never ends is refused with 400.

The program prints each statement that does not hold and answers how many hold. `main` returns the total.

Imports:

- `import Std.Http.Server.Files as Files`
- `import Std.Http.Server.Upload as Upload`
- `import Std.Http.Server.Proxy as Proxy`
- `import Std.Http.Server.Flow as Flow`
- `import Std.Http.Multipart.Reader as Reader`
- `import Std.Http.Range as Range`

## Grill Log

- **Q:** Why read the file through a real server rather than calling the file answer directly? **A:** Ranges, `Content-Length`,
  the cut-off of a body that fails, and the report of how it ended all happen on the wire.
- **Q:** Why test the form reader at several piece sizes? **A:** The reader is required to give the same result whatever the
  division of the bytes, and a single size would not show a division that goes wrong.

## Referenced by

[[Std Http]] · [[Std Http Server]] · [[Std Http Server Files]] · [[Std Http Server Upload]] · [[Std Http Server Proxy]] · [[Std Http Server Flow]] · [[Std Http Multipart Reader]] · [[Std Http Range]]
