---
type: module
path: "@root/test-fixtures/barename/Taps/Sink.pudu"
fidelity: Active
aliases: [Barename Taps Sink Fixture]
tags: [module, test, attributes]
---
# Barename Taps Sink Fixture

Exports a second `Sink` type whose `Named` implementation answers `tap`. Reached in [[src/test-fixtures/barename/Main]] only through the qualified name `Taps.Sink`.

```pudu
module Taps.Sink

import Pipes.Sink {Named}

export type Sink = { emit: Int }

impl Named for Sink {
  fn named(self: &Self) -> Str { "tap {self.emit}" }
}
```

Expected: no diagnostic on its own.

## Grill Log

- **Q:** Why is this module not the bare `Sink`? **A:** It is imported under its own qualifier, so a bare `Sink` in the importing module does not stand for it.


## Referenced by

[[src/test-fixtures/barename/Main]] · [[src/test-fixtures/barename/Pipes/Sink]]
