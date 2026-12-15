---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Aead.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Runtime]]"
grammar: "[[grammar/haskell]]"
tags: [module, runtime, crypto, aead]
aliases: [Eval Aead]
---

# Eval Aead

## Purpose

Authenticated encryption for the evaluator: a message is encrypted and tagged together, and a tag that
does not match is refused.

## Interface

```haskell
sealBytes :: ByteString -> ByteString -> ByteString -> ByteString -> Maybe ByteString
openBytes :: ByteString -> ByteString -> ByteString -> ByteString -> Maybe ByteString
```

Arguments are key, nonce, message and associated data. The key is 32 bytes and the nonce 12. Sealing
appends a 16-byte tag to the ciphertext.

## Algorithm

Sealing prepares the cipher state from the key and nonce, absorbs the associated data, encrypts the
message, and appends the finalised tag. Opening splits off the last 16 bytes as the carried tag,
recomputes the tag over the decrypted message, and compares the two with a constant-time equality.

## Negative Logic (Prohibited Paths)

- No plaintext is returned when the tag comparison fails.
- No error reason is distinguished: every refusal answers `Nothing`.
- No key or nonce of the wrong length is accepted.

## Grill Log

- **Q:** Why ChaCha20-Poly1305 rather than AES-GCM?
  **A:** It runs at a sensible speed and in constant time without hardware support, which matters for a
  language that also runs where AES instructions are absent.
- **Q:** Why does every failure look the same to a caller?
  **A:** Telling a wrong key from a changed byte tells whoever altered the message which change came
  closer to succeeding.

## Referenced by

[[Runtime]]
