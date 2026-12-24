---
type: module
path: "@root/test-fixtures/stdlib/UsesTimeAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Time All]
---

# Uses Time All

## Purpose and interface

A moment with a known place in the calendar: the first second of 2021, in milliseconds since the epoch.

Stated rather than read from the clock, so every answer below is a fixed one. Two of the exports do read the clock, and they are asked only for what is true of any reading.

The interchange text covers an offset and a fraction of a second, refused forms, and the round trip of `toRfc3339Millis`. `main` answers 46.

Imports:

- `import Std.Result as Result`
- `import Std.Time as Time`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A moment, in each unit it can be said in.

## Referenced by

[[Std Result]] · [[Std Time]]
