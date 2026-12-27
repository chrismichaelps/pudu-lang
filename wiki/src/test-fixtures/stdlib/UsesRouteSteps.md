---
type: module
path: "@root/test-fixtures/stdlib/UsesRouteSteps.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Route Steps]
---

# Uses Route Steps

## Purpose and interface

What the steps around routes promise: a step wraps the answer of the route it guards, the steps of an outer
group run before those of a group inside it, and no step runs for a path or a method the group does not answer.

The fixture has 13 statements and calls handlers without a port. Each check dispatches a request to a router or
to a server handler and compares the status and the body that come back.

Imports:

- `import Std.Http as Http`
- `import Std.Http.Message as Message`
- `import Std.Http.Server.Reply as Reply`
- `import Std.Http.Server.Route as Route`
- `import Std.Http.Server as Server`
- `import Std.Option as Option`

## Grill Log

- **Q:** Why call handlers without a port? **A:** The steps and the routing decide the answer before any bytes
  are written, so a check does not need a socket to show the order of the steps or the refusals.

## Referenced by

[[Std Http]] · [[Std Http Server]] · [[Std Http Server Route]] · [[Std Http Server Reply]] · [[Std Http Message]]
