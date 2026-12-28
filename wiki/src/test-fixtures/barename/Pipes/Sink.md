---
type: module
path: "@root/test-fixtures/barename/Pipes/Sink.pudu"
fidelity: Active
aliases: [Barename Pipes Sink Fixture]
tags: [module, test, attributes]
---
# Barename Pipes Sink Fixture

Exports the `Sink` type and the `Named` trait, whose implementation answers `pipe` and the emit count. This is the module the bare name in [[src/test-fixtures/barename/Main]] stands for.

```pudu
module Pipes.Sink

export trait Named {
  fn named(self: &Self) -> Str
}

export type Sink = { emit: Int }

impl Named for Sink {
  fn named(self: &Self) -> Str { "pipe {self.emit}" }
}
```

Expected: no diagnostic on its own.

## Grill Log

- **Q:** Why does this module declare the same type name as `Taps.Sink`? **A:** The fixture needs two modules declaring `Sink` so the bare name must be resolved by the import, not by the name alone.


## Referenced by

[[src/test-fixtures/barename/Main]] · [[src/test-fixtures/barename/Taps/Sink]]
