---
type: module
path: "@root/lib/Std/Text/Encoding.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, text, bytes]
aliases: [Std Text Encoding]
---

# Std Text Encoding

## Purpose and interface

Read bytes as text and write text as bytes in five encodings, with byte order marks and a guess for bytes
that name no encoding.

- `type Encoding = Utf8 | Utf16Little | Utf16Big | Windows1252 | Latin1`.
- `type Problem = Damaged(Int) | NoByteFor(Char)`.
- `decode(source: &Bytes, encoding) -> Result[Str, Problem]`, strict reading.
- `decodeLossy(source: &Bytes, encoding) -> Str`, reading with U+FFFD in place of damage.
- `encode(text, encoding) -> Result[Bytes, Problem]`, writing without a mark.
- `markOf(encoding) -> Bytes`, the bytes that name the encoding at the front of a file; empty when it has none.
- `guess(source: &Bytes) -> Encoding`, the encoding the bytes appear to use.
- `explain(problem: &Problem) -> Str`, a sentence saying what is wrong.

## Semantics

- UTF-8 is read and written directly. A UTF-8 mark at the front is not part of the text.
- UTF-16 little and big endian read surrogate pairs as one character. A lone surrogate, or a unit cut short at
  the end, is damage. A byte order mark of the matching order at the front is not part of the text.
- Windows-1252 maps the bytes 0x80 to 0x9F to their assigned characters. The five bytes the code page leaves
  unassigned (0x81, 0x8D, 0x8F, 0x90, 0x9D) read as the control characters of the same number. Writing a
  character refuses it when the code page has no byte for it.
- Latin-1 maps each byte to the character of the same number and is never damaged. Writing refuses any
  character past U+00FF.
- Strict `decode` answers `Damaged` with the byte place of the first damaged byte. It counts from the start
  of the bytes, including a mark.
- `decodeLossy` writes U+FFFD once for each damaged run, and continues after it.
- `encode` writes no mark. `markOf` gives the mark for a caller that wants one.
- `guess` checks the marks of UTF-8, UTF-16 little and UTF-16 big in that order. Without a mark it answers
  UTF-8 when the bytes are valid UTF-8 and Windows-1252 otherwise. Without a mark the answer is a guess.

## Examples

```
Encoding.decodeLossy(&bytesOf([104u8, 255u8, 105u8]), Encoding.Utf8)  // "h\u{fffd}i"
Encoding.encode("€", Encoding.Windows1252)                            // Ok(bytes 0x80)
Encoding.encode("€", Encoding.Latin1)                                 // Err(NoByteFor('€'))
```

## Grill Log

- **Q:** One U+FFFD for each damaged byte, or for each damaged run? **A:** Each damaged run. _Rationale:_ this is the
  Unicode replacement convention, and one bad byte inside a multi-byte sequence then reads as one mark instead
  of several. _Rejected:_ one mark per byte.
- **Q:** Refuse the five unassigned Windows-1252 bytes? **A:** No, they read as control characters of the same
  number. _Rationale:_ files that hold them decode, and writing the text back gives the same bytes. _Rejected:_
  refusing them, which rejects files that otherwise read correctly.
- **Q:** Does `guess` settle the encoding when there is no mark? **A:** No. _Rationale:_ valid UTF-8 is strong
  evidence but not proof, and Windows-1252 accepts any byte. The answer is a guess and callers should prefer
  an encoding stated elsewhere. _Rejected:_ reporting the guess as a fact.
- **Q:** Keep the mark in the text when decoding? **A:** No, the mark is part of the file and not of the text.
  _Rationale:_ a kept mark appears as an invisible character in every later comparison. _Rejected:_ keeping it.
- **Q:** Decode damaged input as an error or as replaced text? **A:** Both. Strict `decode` names the first
  damaged place, and `decodeLossy` replaces it. _Rationale:_ a caller that must not guess needs the error, and
  a caller that displays text needs the replacement. _Rejected:_ one mode for both.

## Referenced by

[[src/Std/_MOC]] · [[Std Text]] · [[Std Bytes]] · [[Uses Text Encoding All]]
