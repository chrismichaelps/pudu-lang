---
type: module
path: "@root/test-fixtures/stdlib/UsesTestOutRandomAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Test Out Random All]
---

# Uses Test Out Random All

## Purpose and interface

A printer with no separator, no ending and no prefix.

The writing calls are checked through this one, so running the fixture puts almost nothing on the stream: every piece handed to it is empty, and only rendering a value has anything of its own to say. What those calls would have written is checked through the pure rendering call instead, which is the point of that call existing.

Imports:

- `import Std.List as List`
- `import Std.Option as Option`
- `import Std.Out as Out`
- `import Std.Random as Random`
- `import Std.Result as Result`
- `import Std.Test as Test`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** Checks that hold and checks that do not, each kind built by its own call.

## Referenced by

[[Std List]] · [[Std Option]] · [[Std Out]] · [[Std Random]] · [[Std Result]] · [[Std Test]]
