---
type: module
path: "@root/test-fixtures/derive/StdJsonDefaults.pudu"
fidelity: Active
grammar: "[[grammar/pudu]]"
tags: [module, fixture, derive]
---

# Derive StdJson Defaults Fixture

## Purpose and contract

Derive Json.Encode, Json.Decode and Show over defaults of each kind. A record holds integers, a negative integer written as text, a `Float64` written as an integer, `Option` fields with a literal and with `null`, texts that look like other literals, an array, and a skipped field with a default. A named variant payload carries `@json`, `@default` and `@skip`. A positional payload is not defaulted. A default that is a sum value and a default that is not valid JSON for its field are read in full.

Assert that a missing key takes its default, that an explicit key is read as written, that a skipped field never reads the input, and that a default which does not decode fails with a located error ending `in its default`.

## Grill Log

- **Q:** Why keep a text that looks like a literal as a text in a `Str` field? **A:** The field's type decides: `"true"` and `"null"` are the text the author wrote for a `Str`, and a `Str` default never becomes a boolean or an absent value.

## References

[[Derive Library Spec]] · [[Derive Design]] · [[Std Json]] · [[Type Field Literal]] · [[src/_MOC]]

## Referenced by

[[Derive Library Spec]] · [[Std Json]]
