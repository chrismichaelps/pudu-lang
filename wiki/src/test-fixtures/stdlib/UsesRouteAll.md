---
type: module
path: "@root/test-fixtures/stdlib/UsesRouteAll.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Route All]
---

# Uses Route All

## Purpose and interface

A request as it reaches a router, built here rather than taken from a connection: a handler is given a request and nothing else, which is what makes one checkable without a socket.

Imports:

- `import Std.Http as Http`
- `import Std.Http.Server.Reply as Reply`
- `import Std.Http.Server.Route as Route`
- `import Std.Map as Map`
- `import Std.Option as Option`

## Grill Log

- **Q:** Why does this fixture check the behaviour it states? **A:** A target is split into its path and its query.

## Referenced by

[[Std Http]] · [[Std Http Server Reply]] · [[Std Http Server Route]] · [[Std Map]] · [[Std Option]]
