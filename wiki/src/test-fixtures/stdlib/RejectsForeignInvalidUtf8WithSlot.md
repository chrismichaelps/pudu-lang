---
type: module
path: "@root/test-fixtures/stdlib/RejectsForeignInvalidUtf8WithSlot.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, foreign, text, rejection]
aliases: [Rejects Foreign Invalid Utf8 With Slot]
grammar: "[[grammar/pudu]]"
---

# Rejects Foreign Invalid Utf8 With Slot

## Purpose and interface

Refusal fixture for a foreign call that both writes an owned box through an `out` slot and returns text that is not valid UTF-8. The symbol `pudu_ffi_cpp_invalid_utf8_with_box` produces `out box: owned Box by deleteBox` and a `Str` result. The file's comment explains that the call fails on the text, but the box it wrote is still owed a release, because the library's work happened whatever the decoding showed.

## Grill Log

- **Q:** Why is the box still owed a release? **A:** The file comment says nothing above the boundary learns the address to release it by hand, so the declared release must still apply on the failure path.

## Referenced by

[[00-INDEX]]
