---
type: module
path: "@root/lib/Std/StringView/Search.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
aliases: [Std StringView Search]
---
# Std StringView Search

## Purpose and interface

Pure UTF-8 byte-unit operations. Export compare, findLastFrom, findFirstOf,
findLastOf, findFirstNotOf, findLastNotOf, copyInto, Units and units. Operands
are Str, never StringView, avoiding an import cycle. Units implements
[[Std Iter]] Sequence[Int, UInt8] without staging an encoded array.

## Invariants

Build a byte set from the needle once per set-search; offsets may point into
UTF-8 scalars. Forward positions are checked; reverse positions clamp to the
last byte. Nonempty bounded substring searches floor the prefix end to a
scalar boundary before calling the shared reverse primitive. Empty needles
return min(from, size), including interior-byte positions. Negative positions
refuse. copyInto clamps count to remaining bytes but refuses invalid source
positions, negative counts and insufficient destination capacity without any
write. Copy exact UInt8 values, without appending a terminator. No IO.

## Dependencies and consumers

[[Std StringView]] · [[Std Iter]] · [[Eval TextView]]

## Grill Log

- **Q:** Why do the search operands take `Str` instead of `StringView`? **A:** `StringView` depends on this module's neighbours; taking `Str` keeps the import graph acyclic. Callers holding a view pass its text.
- **Q:** Should `copyInto` write a partial result when the destination is too small? **A:** No. The whole request (source positions, negative counts, destination capacity) is validated before the first byte is written, so a refused call leaves the array untouched.
- **Q:** Why does `units` borrow the text's backing bytes instead of encoding a copy? **A:** The walk is restartable over the original bytes, so iterating text does not stage an encoded array.

## Referenced by

[[src/Std/_MOC]] · [[Std Views Delivery]]
