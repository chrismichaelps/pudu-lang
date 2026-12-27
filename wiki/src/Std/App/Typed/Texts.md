---
type: module
path: "@root/lib/Std/App/Typed/Texts.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, parsing, typed]
aliases: [Std App Typed Texts]
---
# Std App Typed Texts
## Purpose
Named texts, such as query values, form fields, path parameters and configuration settings, read as the JSON a declared type decodes, so the type decides what a text stands for.
## Interface
`Texts` — a place holding texts by name: the one under a name, every one under it, and whether any name begins with a prefix.

`document(shape, texts)` — the JSON the place holds for a shape. `names(shape)` — every dotted name a shape reads, for a source that must be asked by name.
## Governance and algorithm
**A text stands for what the type wants.** A query or a setting holds text alone, so the type's shape says whether `8080` is a whole number, a decimal, a truth or a word. A text that does not read as what the type wants stays text, and decoding then reports what it had to be.

**Truth has a fixed spelling set.** `true`, `yes`, `on` and `1` are true, and `false`, `no`, `off` and `0` are false, compared without case and surrounding space. Any other text is not a truth and stays text.

**A record reads under dotted names.** A field of a record inside a record is read under both names, as `address.city`. An optional record is present when any of its names is present.

**An optional value written empty is absent.** An empty text for an optional scalar counts as nothing written, so an empty form field does not become an empty string the type must accept.

**Lists take every value written.** A list field is read from every text written under its name, in the order written.

**Nesting of optional records is bounded for names.** The names a shape reads stop after four levels of optional records, since a type may hold itself through one and its names would otherwise have no end.

**A sum reads a name as a choice.** A text is written as a one-key object keyed by the text when the sum's shape lists it as a variant with no payload, so a query value can select such a variant.

**Fractions keep the text.** A decimal is kept as written and not converted to a binary floating point, so the value a type receives is the value that was sent.
## Grill Log
- **Q:** Let every text be a string and convert in the handler? **A:** No; the type says what the text stands for. _Rationale:_ the conversion is then written once, where the type is declared, and a handler cannot read a number as a word by mistake. _Rejected:_ per-handler conversion.
- **Q:** Keep decimals as binary floating point? **A:** No; as the text written. _Rationale:_ money and thresholds written in decimal should not change on the way in. _Rejected:_ floating-point reads.
- **Q:** Accept every spelling of a truth? **A:** No; a fixed set. _Rationale:_ a set that is listed can be documented and tested, and a spelling outside it is more likely a typo than a meaning. _Rejected:_ any non-empty text as true.
## Referenced by
[[src/Std/_MOC]] · [[Std App Typed]] · [[Std App Settings]] · [[Std Json]]
