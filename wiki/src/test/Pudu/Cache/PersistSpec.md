---
type: module
path: "@root/test/Pudu/Cache/PersistSpec.hs"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/haskell]]"
tags: [module, test, cache]
aliases: [Persist Spec]
---

# Persist Spec

## Purpose and interface

Property tests for the product cache's storage format. Each property encodes a value with
`encodeFor`, decodes it with `decodeWith`, and requires the result to equal the input. The
properties cover integers of bounded and unbounded width, floating constants compared bit for
bit, and the derive surface syntax (attributes, requests, compile-time loops, and derive
declarations).

Exports `persistProperties`, a list of named property actions consumed by the test runner.

## Grill Log

- **Q:** Why compare floats by their bit pattern rather than by value? **A:** Equality on floats
  treats the two zeros as equal and never equates NaN with itself, so a stored negative zero or a
  NaN payload could change without a failure. Comparing the 64-bit word catches both.
- **Q:** Why are the integer extremes listed explicitly alongside random values? **A:** Random
  generation rarely reaches the 62-bit boundary where the encoding changes representation, so the
  boundary values are tested on every run.

## Referenced by

[[00-INDEX]]
