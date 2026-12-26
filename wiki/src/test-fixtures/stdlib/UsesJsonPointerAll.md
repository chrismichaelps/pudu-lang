---
type: module
path: "@root/test-fixtures/stdlib/UsesJsonPointerAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, json, json-pointer]
aliases: [Uses Json Pointer All]
grammar: "[[grammar/pudu]]"
---

# Uses Json Pointer All

## Purpose and interface

Executable fixture for [[Std Json Pointer]]. It answers how many of its 47 assertions held, and the
spec [[Json Change Spec]] compares that count with 47.

Imports:

- `import Std.Json as Json`
- `import Std.Json.Pointer as Pointer`

The assertions cover:

- reading the whole document, keys containing slashes, tildes, percent signs, carets, bars,
  backslashes, quotes and spaces, and list positions;
- each address written back unchanged by `render` after `parse`;
- refusals as `Malformed` for text that does not start with a slash and for an invalid tilde escape;
- refusals as `Missing` for a position past the end, a leading zero, `-` when reading, a non-digit
  step, and a position too large for an `Int`;
- adding, removing and replacing in objects and lists, including the `-` position for `add`.

## Grill Log

- **Q:** Why does the fixture read keys that need escaping? **A:** An address with `~1` or `~0` is
  the case most likely to be read wrongly, so each special character is read back and compared with
  the text the standard gives for it.
- **Q:** Why check `render` after `parse` on each address? **A:** The round trip is the guarantee
  that an address names one value and that no two addresses name the same one. A reader that accepted
  an address and wrote a different one would break that guarantee without any single read failing.

## Referenced by

[[Std Json Pointer]] · [[Json Change Spec]]
