---
type: module
path: "@root/test-fixtures/stdlib/UsesOtlp.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Otlp]
---

# Uses Otlp

## Purpose and interface

A finished span of the shape a request produces: recorded, named, with a note on it and an ending.

Imports:

- `import Std.App.Otlp {NothingToSend}`
- `import Std.App.Otlp as Otlp`
- `import Std.App.Trace as Trace`
- `import Std.Json as Json`
- `import Std.Option as Option`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** 1. The document has the one envelope every collector reads

## Referenced by

[[Std App Otlp]] · [[Std App Trace]] · [[Std Json]] · [[Std Option]]
