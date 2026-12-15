---
type: module
path: "@root/src/Pudu/Backend/Runtime/Kernel/Blake2.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Native BLAKE2b Kernels]
---
# Native BLAKE2b Kernels

Export the family's runtime parts and their prerequisites.

BLAKE2b at 32 and 64 bytes of output, unkeyed.

## Grill Log

- **Q:** Is there a limit on the message length? **A:** Yes, implicitly. The message counter is one 64-bit word, so inputs past that size are not reachable.

Message counter held as one 64-bit word; inputs past that are not reachable.

## Referenced by

[[Native Kernel Runtime]] · [[Native Builtin Kernels]]
