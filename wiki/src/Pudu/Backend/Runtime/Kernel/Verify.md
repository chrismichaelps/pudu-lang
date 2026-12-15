---
type: module
path: "@root/src/Pudu/Backend/Runtime/Kernel/Verify.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native Signature Kernels]
---
# Native Signature Kernels

Export the family's runtime parts and their prerequisites.

RSASSA-PKCS1-v1_5 over SHA-256 and ECDSA over P-256 with SHA-256, as the interpreter's library answers them. The curve arithmetic is the same affine addition and doubling, with the same equality tests on unreduced inputs, so a point off the curve answers alike.

## Grill Log

- **Q:** Which signature schemes does the verifier cover? **A:** RSASSA-PKCS1-v1_5 over SHA-256 and ECDSA over P-256 with SHA-256, answered as the interpreter's library does.

Follow the reference step by step rather than a faster coordinate system, whose results differ for invalid keys.

## Referenced by

[[Native Kernel Runtime]] · [[Native Builtin Kernels]]
