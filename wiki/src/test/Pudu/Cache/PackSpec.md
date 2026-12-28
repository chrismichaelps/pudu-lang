---
type: module
path: "@root/test/Pudu/Cache/PackSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, cache, pack]
aliases: [Pack Spec]
---

# Pack Spec

## Purpose and interface

Property tests for the pack file that carries compiled products beside a library. Each property writes a pack with `writePack`, opens it with `openPack`, and reads entries back with `readPacked`. The properties cover three cases:

- every product put in a pack reads back whole, and names that were never stored read as absent
- a pack written by another compiler identity, a shorter name, a missing file, or a file that is not a pack opens as no pack
- a pack cut short opens as no pack when its heading is cut, and loses its last product when only its final byte is cut

Exports `packProperties`, a list of named property actions consumed by the test runner.

## Grill Log

- **Q:** Why do the sizes include an empty product and more than one read of a file? **A:** The empty product checks a zero-length payload. The larger products are read in more than one step, so a short read would show up as a wrong payload.
- **Q:** Why is the last product's loss tested by cutting one byte? **A:** A pack is whole or absent. Cutting the final byte shows that the table still lists a product whose payload is incomplete, and that the reader treats that product as absent rather than returning short bytes.

## Referenced by

[[00-INDEX]]
