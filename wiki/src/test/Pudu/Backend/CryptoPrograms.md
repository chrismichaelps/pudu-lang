---
type: module
path: "@root/test/Pudu/Backend/CryptoPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Crypto Programs]
---
# Backend Crypto Programs

Export cryptoSuccessPrograms. Programs print digests, keyed digests, derived
keys, sealed messages and signature verdicts for published vectors, and the
refusals of forged, truncated and malformed inputs.

## Resolved Grill Log

Vectors come from the algorithms' specifications, so the native runtime and
the interpreter's library are checked against a third answer.

## Grill Log

- **Q:** Why check digests against published vectors? **A:** A published vector is an independent answer, so a digest that matches the vector is correct by an outside reference.
- **Q:** Why are sealed messages and verdicts included? **A:** Sealing and signature checks depend on the same primitives, so a broken primitive shows in both.

## Referenced by

[[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[Native Builtin Kernels]]
