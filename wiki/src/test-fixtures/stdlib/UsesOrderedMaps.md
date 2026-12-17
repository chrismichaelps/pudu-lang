---
type: module
path: "@root/test-fixtures/stdlib/UsesOrderedMaps.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Ordered Maps]
---

# Uses Ordered Maps

## Purpose and interface

What the three ordered maps promise, including the cases that are easy to get wrong: an empty structure, a key that is absent, a boundary that falls exactly on an entry, and a re-insertion that must not move anything.

Each check answers 1, so the total names how many held and a failure says how far short rather than only that something broke.

Imports:

- `import Std.EnumMap as EnumMap`
- `import Std.LinkedMap as LinkedMap`
- `import Std.SortedMap as SortedMap`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A postage table: the rate for a weight is the heaviest bracket at or below it, which is the question `Map` cannot ask.

## Referenced by

[[Std EnumMap]] · [[Std LinkedMap]] · [[Std SortedMap]]
