---
type: module
path: "@root/test-fixtures/derive/StdJsonValue.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive, json]
aliases: [Derive Std Json Value]
---

# Derive Std Json Value

## Purpose and interface

Executable fixture for the JSON derive on a record with JSON-valued fields. `Event` has an integer, a `Json.Json`
payload, an optional `Json.Json`, and an array of `Json.Json`. `main` builds an event, encodes it, decodes the text
back, re-encodes the result, and compares it with the first text. It then decodes a document with the optional field
absent and the payload missing, and reports the payload field. The output combines the encoded text, a marker for
equality or the re-encoded text, and the absent result.

## Grill Log

- **Q:** Why does a missing payload get decoded at all? **A:** The absent case is the one the derive must handle, so
  the fixture checks the behavior of the decoder when a field is not in the input.

## Referenced by

derive/InferredSelection · derive/SumMismatch
