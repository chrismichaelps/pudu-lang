---
type: module
path: "@root/test-fixtures/stdlib/UsesTrace.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Trace]
---

# Uses Trace

## Purpose and interface

What following one piece of work promises.

The decision worth checking is the one that differs from every other module here: a header that cannot be read starts a new trace rather than refusing the request, because a service that fails over a malformed diagnostic has made the diagnosis into the outage.

Imports:

- `import Std.App.Trace as Trace`
- `import Std.Option as Option`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A header the format itself gives as an example.

## Referenced by

[[Std App Trace]] · [[Std Option]]
