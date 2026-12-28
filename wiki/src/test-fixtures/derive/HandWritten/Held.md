---
type: module
path: "@root/test-fixtures/derive/HandWritten/Held.pudu"
fidelity: Active
tags: [fixture, derive, strategy]
aliases: [Hand Written Held Fixture]
---
# Hand Written Held Fixture

## Purpose and interface

Define a sealed record whose strategy read always fails, and a generic wrapper whose strategy holds when its parameter's strategy holds. Both implementations are written in this module, not in the strategy's module.

## Grill Log

- **Q:** Why is the wrapper's implementation conditional on its parameter? **A:** Its read calls the parameter's strategy with `?`, so its answer depends on that parameter.

## Referenced by

[[Hand Written Fixture]] · [[Derive Library Spec]]
