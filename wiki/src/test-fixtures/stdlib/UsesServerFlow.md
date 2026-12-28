---
type: module
path: "@root/test-fixtures/stdlib/UsesServerFlow.pudu"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, fixture, stdlib]
aliases: [Uses Server Flow]
---

# Uses Server Flow

## Purpose and interface

What an answer written while it is sent promises, checked against a real server rather than a stub.

The fixture has 30 statements and runs against a real server. It covers the answers written while they are sent: a produced body, a list of server-sent events, a file, and a WebSocket conversation, each as [[Std Http Server Deliver]], [[Std Http Server Flow]] and [[Std Http Server Talk]] describe them.

The check that matters most here is the one on a cut body: the client must be able to tell it is not whole, so
a body that fails must not end with a terminator and must close the connection.

Imports:

- `import Std.Http as Http`
- `import Std.Http.Server as Server`
- `import Std.Http.Server.Flow as Flow`
- `import Std.Http.Server.Talk as Talk`
- `import Std.Net as Net`
- `import Std.Result as Result`

## Grill Log

- **Q:** Why does this fixture run against a real server rather than calling the producers directly? **A:** The
  framing, the terminator and the closing of a cut connection happen on the wire, and a direct call to a
  producer does not show them.

## Referenced by

[[Std Http]] · [[Std Http Server]] · [[Std Http Server Deliver]] · [[Std Http Server Flow]] · [[Std Http Server Talk]] · [[Std Net]] · [[Std Result]]
