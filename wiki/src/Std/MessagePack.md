---
type: module
path: "@root/lib/Std/MessagePack.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, serialization]
aliases: [Std MessagePack]
---

# Std MessagePack

## Purpose and interface

Encode and decode MessagePack values, with moments in the timestamp extension.

- `type Value = Nil | Flag(Bool) | Whole(Int) | Large(UInt64) | Real(Float64) | Text(Str) | Raw(Bytes) | Items(Array[Value]) | Fields(Array[(Value, Value)]) | Extension(Int, Bytes)`.
- `type Problem = Truncated(Int) | Trailing(Int) | NotText(Int) | Reserved(Int) | TooDeep(Int)`.
- `type Moment = { seconds: Int, nanoseconds: Int }`.
- `DEPTH_LIMIT = 512`, `TIMESTAMP = -1`.
- `encode(value: &Value) -> Bytes`.
- `decode(source: &Bytes) -> Result[Value, Problem]`, one value and nothing after it.
- `decodeFirst(source: &Bytes) -> Result[(Value, Int), Problem]`, the value at the front and the bytes it took.
- `field(value: &Value, name: Str) -> Option[Value]`, the value a map holds for a text key.
- `timestamp(moment: &Moment) -> Option[Value]`, a moment as a timestamp extension.
- `momentOf(value: &Value) -> Option[Moment]`, the moment a timestamp extension holds.
- `explain(problem: &Problem) -> Str`.

## Semantics

- Every number and count is written in its shortest form. Whole numbers use the smallest integer form that
  holds them, from the positive fixint through the 64-bit forms, and negative numbers likewise down to the
  negative fixint.
- Reals are written as binary64. Binary32 is read, widened without loss, and never written.
- `Large` holds a whole number past the range of `Int`. A whole number that fits `Int` decodes as `Whole`.
- A map keeps its pairs in the order written, repeated keys included. `field` answers the last pair for a key.
- A count larger than the bytes left in the input is refused before any item is read, with `Truncated` at the
  start of the value. A map needs two bytes for each pair, so its count is checked against half the bytes left.
- Nesting of arrays and maps may reach `DEPTH_LIMIT`, 512 levels. A deeper value is refused with `TooDeep`.
- Text must be UTF-8, or the value is refused with `NotText`. Byte 0xC1 begins no value and is refused with
  `Reserved`. Bytes after the one value are refused with `Trailing` by `decode`.
- `timestamp` writes the 4-byte form when the seconds fit 32 bits and nanoseconds are zero, the 8-byte form when
  the seconds fit 34 bits, and otherwise the 12-byte form with signed 64-bit seconds. Nanoseconds outside
  0 to 999,999,999 answer `None`.
- `momentOf` reads all three forms. Any other extension type, any other length, or nanoseconds at or past one
  billion answer `None`.
- `encode` stops the program when a count is past 4,294,967,295 or an extension type lies outside -128 to 127.
  Such a value has no MessagePack form.

## Examples

```
let value = MessagePack.Fields([(MessagePack.Text("ok"), MessagePack.Flag(true))])
MessagePack.encode(&value)  // 0x81a26f6bc3
```

## Grill Log

- **Q:** Write binary32 reals when they hold exactly? **A:** No, always binary64. _Rationale:_ one width for
  reals keeps every value exact, and a single rule is easier to check. Binary32 is still read. _Rejected:_
  choosing the narrower width per value.
- **Q:** Read a count before checking it against the input? **A:** The count is checked first. _Rationale:_ a
  claimed count of four billion items would otherwise reserve memory before the first item fails.
  _Rejected:_ reading items until the input ends.
- **Q:** Allow nesting without a limit? **A:** No, the limit is 512. _Rationale:_ input controls the depth of
  nesting, so an unlimited depth lets a small input exhaust the stack. _Rejected:_ no limit.
- **Q:** Keep repeated map keys? **A:** Yes, in order, and `field` answers the last. _Rationale:_ the format
  allows them, and dropping them would change bytes on a round trip. _Rejected:_ a dictionary that keeps one
  value per key.
- **Q:** What happens to whole numbers past `Int`? **A:** They decode as `Large(UInt64)`. _Rationale:_ `Int` is
  the language integer, so a larger value must neither wrap nor lose digits. _Rejected:_ refusing them, and
  storing them as reals.
- **Q:** Which timestamp form does `timestamp` write? **A:** The shortest form that holds the moment, and
  `momentOf` reads all three. _Rationale:_ the extension defines three forms and a reader must accept each.
  _Rejected:_ writing only the 12-byte form.
- **Q:** Should `encode` return a `Result` for a count or extension type that has no form? **A:** No, it stops
  the program. _Rationale:_ only a program's own value reaches it, never decoded input, so it is a mistake in
  the program, and a `Result` would make every caller handle it. _Rejected:_ a `Result` return from `encode`.

## Referenced by

[[src/Std/_MOC]] · [[Std Bytes]] · [[Std Option]] · [[Uses MessagePack All]]
