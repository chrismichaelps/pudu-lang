---
type: module
path: "@root/lib/Std/Mime.pudu"
fidelity: Active
tags: [module, stdlib, mime, http, media-type]
aliases: [Std Mime]
---
# Std Mime

## Purpose

Parse, format, classify, and negotiate Multipurpose Internet Mail Extensions (MIME) Media Types (RFC 2045, RFC 6838).
Provides an authoritative registry of over 60 common file extensions and media types, and implements HTTP `Accept` content negotiation.

## Interface

### Types
- `MediaType = { primaryType: Str, subType: Str, parameters: Array[(Str, Str)] }`: Structured media type representation.

### Parsing & Formatting
- `parse(input: Str) -> Option[MediaType]`: Parses media type strings such as `application/json; charset=utf-8`.
- `format(media: &MediaType) -> Str`: Serializes a structured `MediaType` back to canonical wire format.
- `parameter(media: &MediaType, name: Str) -> Option[Str]`: Extracts a named parameter value (case-insensitive).

### Extension Registry
- `fromExtension(ext: Str) -> Str`: Maps a file extension (e.g. `"json"`, `".png"`, `"html"`) to its canonical MIME type string. Defaults to `"application/octet-stream"` for unknown extensions.
- `toExtension(mime: Str) -> Option[Str]`: Maps a canonical MIME type back to its primary file extension.

### Content Negotiation
- `matches(pattern: Str, target: Str) -> Bool`: Tests if a target media type satisfies a pattern (supporting wildcards `*/*` and `type/*`).
- `negotiate(acceptHeader: Str, available: Array[Str]) -> Option[Str]`: Selects the highest quality matching media type from `available` according to RFC 7231 `Accept` quality values (`q=0.9`).

### Contents Sniffing
- `SNIFF_BYTES = 262`: how many bytes from the front of contents `sniff` reads.
- `sniff(contents: &Bytes) -> Option[Str]`: The media type the bytes open as, from fixed bytes at fixed places (for example `%PDF-`, the PNG signature, `ftyp` brands). Answers `None` for text, pages, vector images, styles and scripts, and for any form with no fixed bytes.

## Algorithm and boundaries

Media types are parsed strictly following RFC 2045 BNF: tokens are separated by `/`, followed by semicolon-delimited parameters (`key=value`).
Quoted parameter values are stripped of their wrapping quotes; the text between them is kept as written.
Type, subtype, and parameter names are compared lower case, and surrounding whitespace is removed with the built-in `trim`.
The extension registry is two module constants, `EXTENSION_TYPES` and `TYPE_EXTENSIONS`, read with one map lookup each rather than a chain of comparisons.
Content negotiation parses quality factor weights (`q=0.0` to `q=1.0`) and orders offers by descending quality with the stable `List.sortOn`, so offers of equal quality keep the order the client wrote them in; the first offer, in that order, that matches an available type wins.

`negotiate` gives each candidate the quality of the most specific range that matches it (full type,
then `type/*`, then `*/*`), so `q=0` on a type refuses it even under a wider range. The highest
quality wins; ties go to the range the client wrote first, then to the earlier candidate.

`sniff` tests a fixed list of signatures in order. A form inside a shared container stands before the form it
refines. It reads at most `SNIFF_BYTES` bytes, so the front of a large file is enough. A Matroska file answers
`video/webm` or `video/x-matroska` from its document type, read within its first 64 bytes. A ZIP archive,
including a document kept in one, answers `application/zip`. The answer names how the bytes begin and does not
claim that the rest is well formed.

## Grill Log

- **Q:** Why include an extension registry in the standard library?
  **A:** Web servers and HTTP response handlers routinely serve static files. Requiring users to hand-roll MIME dictionaries leads to mislabeled headers (e.g. `text/plain` for JavaScript/WASM), breaking browser execution.
- **Q:** How are quality factors handled when omitted?
  **A:** Quality factors default to `1.0` (highest preference) when unspecified, conforming to RFC 7231 §5.3.2.
- **Q:** Order offers of equal quality however the sort leaves them? **A:** No. _Rationale:_ the client
  lists its preferences in order, and a swapping selection sort turned `text/html;q=0.5,
  application/json;q=0.5` into a JSON answer. _Rejected:_ an unstable sort; ranking ties by the
  server's own list.

- **Q:** Try offers in quality order and take the first candidate any of them matches? **A:** No.
  _Rationale:_ a wide range then re-admits a type the client refused with `q=0`. _Rejected:_
  first-match negotiation.
- **Q:** Should `sniff` answer a media type for text, pages, vector images and scripts? **A:** No, it answers
  `None`. _Rationale:_ contents must not be labelled as something a browser would run; text has no fixed bytes
  to test anyway. _Rejected:_ guessing `text/plain` or `text/html` from content.
- **Q:** What does a ZIP-based document answer? **A:** `application/zip`. _Rationale:_ the first bytes of a ZIP
  archive are the same for every document kept in one, and telling them apart needs the archive's entries,
  which are outside a read of the front. _Rejected:_ opening the archive to name its document type.

## Referenced by

[[src/Std/_MOC]] · [[Std Http Server Reply]] · [[architecture/STDLIB]]
