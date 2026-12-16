---
type: module
path: "@root/test/Pudu/Backend/ThreadedArraySpec.hs"
fidelity: Active
aliases: [Native Threaded Array Tests]
---
# Native Threaded Array Tests

## Purpose and interface

Export threadedArrayProperties. Arrays threaded through calls move rather than
copy. Each property compiles a production program under the strict C11 harness
from [[test/Pudu/Backend/FrameRuntimeSpec]], using its `execute` and
`withCompiler` helpers, and checks the box count of the emitted allocator
against a budget. A copy per call would exceed the budget, so the check does
not depend on timing.

Properties:

- An array threaded through a call grows in place: 2,000 calls with a local
  values array, at most 16 boxes.
- A literal argument does not stop the caller's move: 2,000 calls with an array
  literal argument, at most 2,100 boxes. A copy per call would need at least
  4,000.
- A loop in a returned branch moves its array into each call: a `for` loop in
  the `else` branch the function returns, at most 16 boxes.
- A loop around another loop moves its array into each call: the inner loop's
  own jumps do not hide the outer body's moves, at most 16 boxes.

The last two properties fail with 2,000 box copies when jumps to inner loops
are counted as hiding every move.

## Grill Log

- **Q:** Why a separate spec? **A:** FrameRuntimeSpec passed the 500-line limit; the threading properties share one helper set.

## Dependencies and consumers

[[test/Pudu/Backend/FrameRuntimeSpec]] · [[Pudu/Compiler/Lower/TailMove]] · [[Native Frame Runtime Tests]]

## Referenced by

[[src/test/_MOC]] · [[Native Frame Runtime Tests]]
