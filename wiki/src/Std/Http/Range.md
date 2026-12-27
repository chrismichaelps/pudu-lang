---
type: module
path: "@root/lib/Std/Http/Range.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, range]
aliases: [Std Http Range]
---
# Std Http Range
## Purpose
Read a `Range` header against the size of a body and state which bytes it asks for, once the size is known.
## Interface
`Span` is a half-open byte interval, `from` inclusive and `until` exclusive. `Wanted` is `Whole`, `Parts(spans)`
or `Outside`. `wantedOf(header, size)` gives the answer for a body of that size. `lengthOf(span)`, `contentRange(span,
size)` and `outsideRange(size)` give the lengths and the `Content-Range` values.
## Governance and algorithm
Only the `bytes` unit is read. A header in any other unit, or one that does not parse, answers `Whole`, so the
request is served as if it had no range.

**The part count is bounded.** A header with more than 16 parts answers `Whole`, because each part costs a seek and a
head of its own.

**A suffix names the last bytes.** A part with an empty first position asks for the last bytes of the body. A suffix
longer than the body asks for the whole body.

**A part that begins past the end is left out.** Parts that are empty after clipping to the body are dropped. When
every part is dropped, the answer is `Outside`, and the caller states the body's size in `Content-Range`.

**A part that runs past the end is clipped.** Its last position is cut to the body's last byte. A part whose last
position is before its first is malformed and answers `Whole`.

**A request for more bytes than the body has is served whole.** When the parts together are longer than the body,
the answer is `Whole` and not a list of overlapping parts.

**Positions are counted as bytes.** `Content-Range` states `from` and `until - 1` as its inclusive bounds, with the
body's size after the slash.

## Grill Log
- **Q:** Serve overlapping parts when the parts add up to more than the body? **A:** No. Such a request is answered
  with the whole body.
- **Q:** Answer a range in an unknown unit? **A:** No. The whole body is sent, as if no range were asked.
- **Q:** Allow any number of parts? **A:** No. More than 16 parts are answered with the whole body.
- **Q:** Refuse a part that begins past the end? **A:** No. Such a part is dropped, and only when no part remains is the
  answer `Outside`.

## Referenced by
[[src/Std/_MOC]] · [[Std Http]] · [[Std Http Server Files]] · [[Std Http Precondition]] · [[Std Text]]
