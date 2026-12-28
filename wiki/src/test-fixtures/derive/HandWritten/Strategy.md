---
type: module
path: "@root/test-fixtures/derive/HandWritten/Strategy.pudu"
fidelity: Active
tags: [fixture, derive, strategy]
aliases: [Hand Written Strategy Fixture]
---
# Hand Written Strategy Fixture

## Purpose and interface

Define the exported trait `Reads`, with a read and an inherited default `faults` that calls `Self.read`. The module implements `Reads` for Int, and exports a record derive that builds reads and collects faults through the field metadata of the standard library.

## Grill Log

- **Q:** Why is `faults` a default rather than written for each implementation? **A:** The Int implementation inherits it and calls `Self.read`, so the fixture exercises an inherited default reached through a type.

## Referenced by

[[Hand Written Fixture]] · [[Derive Library Spec]]
