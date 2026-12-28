---
type: module
path: "@root/test-fixtures/barename/Main.pudu"
fidelity: Active
aliases: [Barename Main Fixture]
tags: [module, test, attributes]
---
# Barename Main Fixture

`import Pipes.Sink as Sink` binds `Sink` to that module. `Taps.Sink` and `Std.Http` also declare a `Sink`, but a bare `Sink` stands for the module imported under the name. `made()` builds a bare `Sink{emit: 2}`, and `Sink{..first, emit: 4}` copies it.

```pudu
module Main

import Pipes.Sink as Sink
import Std.Http as Http
import Taps.Sink as Taps

/// `Taps.Sink` and `Std.Http` declare a `Sink` too; the module imported under
/// the name is the one a bare `Sink` stands for.
fn made() -> Sink.Sink { Sink{emit: 2} }

fn held(sink: &Sink.Sink) -> Int {
  match sink { case Sink{emit: found} => found }
}

export fn main() -> Str {
  let first = made()
  "{first.named()}, {held(&first)}, {Sink{..first, emit: 4}.named()}, {Taps.Sink{emit: 3}.named()}"
}
```

Expected: no diagnostic; `main` answers `"pipe 2, 2, pipe 4, tap 3"`.

## Grill Log

- **Q:** Why does a bare `Sink` mean `Pipes.Sink` and not another loaded `Sink`? **A:** The import that spells the name decides it, so a type added to another module cannot take the bare name. Resolved under #1497.


## Referenced by

[[Type Interface Graph]] · [[src/Pudu/Type/InterfaceSpec]] · [[src/test-fixtures/barename/Pipes/Sink]] · [[src/test-fixtures/barename/Taps/Sink]]
