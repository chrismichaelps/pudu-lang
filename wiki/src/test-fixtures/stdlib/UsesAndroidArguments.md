---
type: module
path: "@root/test-fixtures/stdlib/UsesAndroidArguments.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, android, encoding]
aliases: [Uses Android Arguments]
grammar: "[[grammar/pudu]]"
---

# Uses Android Arguments

## Purpose and interface

Executable fixture for the argument encoder in `Std.Android`. It compares `Android.encode` output against exact byte arrays for mixed kinds: flag, whole number, text with a length prefix, and long, then narrow kinds (byte, character, short), then doubles and floats carried as double bits with a null object as handle zero, then the most negative long and the empty argument list. It also checks `Android.isNull` on a zero and a non-zero handle.

## Grill Log

- **Q:** Why are the expected arrays written out byte by byte? **A:** The argument layout crosses a boundary that reads raw bytes. A comparison against the exact bytes is the only check that pins the width and order of each kind.

## Referenced by

[[00-INDEX]]
