---
type: module
path: "@root/test-fixtures/stdlib/UsesCryptoSurface.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib, crypto]
aliases: [Uses Crypto Surface]
grammar: "[[grammar/pudu]]"
---

# Uses Crypto Surface

## Purpose and interface

Executable fixture for the wider `Std.Crypto` surface. Helper functions build a key of the required length and a nonce of the required length. The fourteen numbered checks cover HMAC-SHA256 against RFC 4231 test case 2, the keyed digest changing with the key, SHA-512 of the empty message against its published prefix and its 64-byte length, a derived key of the requested length that is deterministic, a sealed message that opens back to its text, sealing that changes the bytes, a sealed length that is the message plus a 16-byte tag, refusal to open with the wrong key, with a changed byte, or with different context, refusal of a key of the wrong length, and a different nonce giving a different seal.

## Grill Log

- **Q:** Why is a key of the wrong length refused rather than padded? **A:** Check 13 expects seal to return nothing for a five-byte key. The fixture also uses an exact key length from `keyLength`, so a shorter key is never silently extended to fit.

## Referenced by

[[00-INDEX]]
