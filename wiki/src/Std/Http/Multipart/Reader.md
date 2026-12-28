---
type: module
path: "@root/lib/Std/Http/Multipart/Reader.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, multipart, streaming]
aliases: [Std Http Multipart Reader]
---
# Std Http Multipart Reader
## Purpose
Read a multipart form as its bytes arrive, in any division, so that a part's content is handed on as it comes and
the reader holds only what it cannot yet tell apart from a boundary.
## Interface
`reading(contentType, limits)` builds a `Reader` from the form's content type, and answers `NoBoundary` when the
type names none. `fed(reader, chunk)` adds bytes. `look(reader)` answers the next step as a `Look`: `Found(piece,
reader)` with a `Piece`, `Hungry(reader)` when more bytes are needed, or `Complete`. A `Piece` is `Began(heading)`,
`Carried(bytes)` or `Finished`.
## Governance and algorithm
The reader moves through five phases: `Opening`, `Dividing`, `Heading`, `Content` and `Ended`. Each look either
moves the reader on or asks for more bytes.

**Bytes before the first boundary are ignored.** The opening phase looks for the first boundary. The first boundary
may begin the form with no line break before it, so the initial buffer is a line break. Once the boundary is found,
everything before it is dropped.

**A boundary must end its line.** After a boundary, the rest of its line may hold only spaces and tabs. A boundary
followed by a closing marker ends the form. Any other text on the boundary's line is refused as malformed.

**Part count is checked when a part begins.** A part beyond the stated `parts` limit is refused as `TooManyParts`
before its headers are read.

**Headers are bounded and parsed once complete.** A part's headers may hold at most 16 KiB, and the headers are
parsed when their blank line has arrived.

**Content is released before its boundary is known.** While in content, the reader releases every byte that cannot
be the start of the boundary marker. It keeps back only as many bytes as a partial marker could need, so the memory
held does not depend on the size of a part.

**The whole form has a byte limit.** Every fed chunk is counted against `wholeBytes`, and exceeding it refuses the
form as `WholeTooLarge`.

**The boundary is bounded.** A boundary longer than 70 bytes is malformed.

## Grill Log
- **Q:** Hold each part whole until its boundary is seen? **A:** No. Content is released as soon as it cannot be
  part of a boundary, so the reader's memory does not grow with a part's size.
- **Q:** Accept text after a boundary on its own line? **A:** No. Only spaces and tabs may follow a boundary before
  its line break.
- **Q:** Count parts after reading their headers? **A:** No. The part limit is checked when the part begins, before
  its headers are read.
- **Q:** Parse headers before the blank line that ends them? **A:** No. Headers are parsed once their end has arrived.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Multipart]] · [[Std Http Server Upload]] · [[Std Http Message]]
