---
type: fixture
path: "@root/test-fixtures/stdlib/UsesCryptoAsymmetric.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [fixture, stdlib, crypto, hkdf, x25519, ed25519, jwt]
aliases: [Uses Crypto Asymmetric]
---
# Uses Crypto Asymmetric

## Purpose

Verifies RFC 5869 HKDF-SHA256, RFC 7748 X25519 (including official test vectors and all-zero small-order public key rejection), RFC 8032 Ed25519 (including official test vectors, `S + L` signature malleability rejection, and small-order key rejection), and EdDSA JWT verification via `Std.App.Jwt` with byte-for-byte interpreter/native C11 parity.

## Resolved Grill Log

- **Q:** Test official RFC vectors rather than only round-trips? **A:** Yes. _Rationale:_ Round-trips alone can hide symmetric bugs; official RFC 5869, RFC 7748, and RFC 8032 test vectors prove interoperability with external implementations.

## Referenced by

[[Std Crypto]] · [[Std App Jwt]] · [[Backend Runtime Kernel Curve25519]]
