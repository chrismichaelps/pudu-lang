---
type: module
path: "@root/src/Pudu/Backend/Runtime/Kernel/Sha3.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native SHA-3 Kernels]
---
# Native SHA-3 Kernels

Export the family's runtime parts and their prerequisites.

SHA3-256 and SHA3-512: the Keccak permutation and the sponge with the SHA-3 domain byte.

## Grill Log

- **Q:** What distinguishes SHA-3 from the raw permutation? **A:** The sponge is run with the SHA-3 domain byte over the Keccak permutation.

One permutation, two rates.

## Referenced by

[[Native Kernel Runtime]] · [[Native Builtin Kernels]]
