---
type: module
path: "@root/test-fixtures/stdlib/UsesUuid.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, uuid, random, encoding]
aliases: [Uses Uuid]
---

# Uses Uuid

## Purpose and interface

Executable fixture for [[Std Uuid]], with [[Std Random]] for seeded and secure bytes and [[Std Bytes]]
for hex and byte conversion. Its exported `main` returns the number of held assertions.

The fixture checks that secure bytes come back at the requested length and that a negative or oversized
request is refused. It checks the nil identifier's bytes, its predicate, and its text form. It checks that
a version 4 identifier records its version and is reproducible from the same seed, that a different seed
gives a different identifier, and that drawing again from the returned generator gives a new identifier.
It checks the variant nibble of version 4 and version 7 identifiers, that a version 7 identifier sorts by
its timestamp, and that two identifiers made in the same millisecond still differ. Text parses back in
lowercase, uppercase, and unhyphenated forms. Text of the wrong length or with bad digits is refused with
the matching error, and byte input that is not sixteen long is refused.

## Grill Log

- **Q:** Why is the generator seeded in this fixture rather than taken from the clock? **A:** Every check
  must answer the same way on every run, so that a failure can be repeated exactly. Secure bytes are
  checked for length and refusal only, since their values cannot be predicted.
- **Q:** Should bytes that are not sixteen long be padded or truncated? **A:** No. They are refused with
  a wrong-length error, so a malformed identifier never becomes a valid one silently.

## Referenced by

[[Std Uuid]] · [[Std Random]] · [[Std Bytes]]
