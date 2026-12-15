---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Core/TextMethod.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Core Text Operations]
---
# Core Text Operations

Owns the closed `CoreTextMethodName` vocabulary re-exported by [[Pudu Core]].
Lowering selects an operation. Emission chooses its implementation.

## Resolved Grill Log

Extract the existing operation tags to keep Core focused on checked IR nodes.
Preserve every constructor and the guard/read split for conversions (`toInt`,
`toIntRadix`, `toFloat`) and byte access. The enum holds no C representation
or runtime state.

## Grill Log

- **Q:** Why are `toInt` and `toFloat` split into a test and a read?
  **A:** Lowering can then build the Option itself from the test, instead of relying on the runtime to construct the layout.
- **Q:** Why do reads carry byte guards?
  **A:** A read is only valid after the guard the primitive lowering emits has passed, so the enum records that dependency rather than checking it again.

## Referenced by

[[src/Pudu/_MOC]] · [[Pudu Core]]
